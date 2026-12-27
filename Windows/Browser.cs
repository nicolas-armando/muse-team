using System.IO;
using System.Text.Json;
using System.Windows;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.Wpf;

namespace MuseTeam;

sealed class Browser : WebView2 {
    static readonly JsonSerializerOptions Json = new() { PropertyNameCaseInsensitive = true };
    static readonly string SideScript = Script("SideChat.js");
    static string Script(string name) {
        using var r = new StreamReader(typeof(Browser).Assembly.GetManifestResourceStream(name)!);
        return r.ReadToEnd();
    }
    public static bool IsMuse(string? url) => Uri.TryCreate(url, UriKind.Absolute, out var u)
        && u.Scheme == "https" && u.Host == "muse.ai" && u.IsDefaultPort;
    string path = "/", previous = "";
    bool reading;
    readonly List<Window> popups = [];
    public bool Ready { get; private set; }
    public async Task Start(CoreWebView2Environment env, bool side, string? fixture = null) {
        await EnsureCoreWebView2Async(env);
        var core = CoreWebView2;
        core.Settings.AreHostObjectsAllowed = false;
        core.Settings.IsPasswordAutosaveEnabled = false;
        core.Settings.IsGeneralAutofillEnabled = false;
        core.NavigationStarting += (_,e) => {
            if (!e.Uri.StartsWith("https://", StringComparison.OrdinalIgnoreCase)
                || (side && !IsMuse(e.Uri))) e.Cancel = true;
        };
        core.NewWindowRequested += async (_,e) => {
            e.Handled = true;
            if (side || !e.IsUserInitiated) return;
            using var hold = e.GetDeferral();
            var popup = new WebView2();
            var w = new Window { Title="Masuk ke Muse", Width=550, Height=740, Content=popup, Owner=Window.GetWindow(this) };
            popups.Add(w);
            w.Closed += (_,_) => { popups.Remove(w); popup.Dispose(); };
            try {
                w.Show();
                await popup.EnsureCoreWebView2Async(env);
                var child = popup.CoreWebView2;
                child.Settings.IsPasswordAutosaveEnabled = false;
                child.NavigationStarting += (_,n) => {
                    if (n.Uri != "about:blank" && !n.Uri.StartsWith("https://")) n.Cancel = true;
                    else w.Title = new Uri(n.Uri).Host;
                };
                child.WindowCloseRequested += (_,_) => w.Close();
                e.NewWindow = child;
            } catch { w.Close(); }
        };
        if (side) {
            core.DownloadStarting += (_,e) => e.Cancel=true;
            core.PermissionRequested += (_,e) => { e.SavesInProfile=false; e.State=CoreWebView2PermissionState.Deny; };
        } else await core.AddScriptToExecuteOnDocumentCreatedAsync(Script("quota.js"));
        if (fixture != null) {
            core.AddWebResourceRequestedFilter("*",CoreWebView2WebResourceContext.All);
            core.WebResourceRequested += (_,e) => e.Response = env.CreateWebResourceResponse(
                new MemoryStream(System.Text.Encoding.UTF8.GetBytes(fixture)),200,"OK","Content-Type: text/html; charset=utf-8");
        }
        var loaded = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        void Done(object? _, CoreWebView2NavigationCompletedEventArgs e) { loaded.TrySetResult(e.IsSuccess); }
        core.NavigationCompleted += Done;
        Ready = true;
        try {
            core.Navigate("https://muse.ai/");
            if (!await loaded.Task.WaitAsync(TimeSpan.FromSeconds(40))) throw new IOException();
        } finally { core.NavigationCompleted -= Done; }
    }
    public void CloseView() {
        Ready = false;
        foreach (var popup in popups.ToArray()) popup.Close();
        Dispose();
    }
    async Task<T> Evaluate<T>(string expression, bool isolated) {
        if (!Ready || !IsMuse(CoreWebView2.Source)) throw new InvalidOperationException();
        var request = new Dictionary<string,object> {
            ["expression"]=expression, ["awaitPromise"]=true, ["returnByValue"]=true
        };
        async Task<JsonElement> Call(string method, object args) {
            var json = await CoreWebView2.CallDevToolsProtocolMethodAsync(method,JsonSerializer.Serialize(args))
                .WaitAsync(TimeSpan.FromSeconds(18));
            return JsonSerializer.Deserialize<JsonElement>(json);
        }
        if (isolated) {
            var tree = await Call("Page.getFrameTree",new {});
            var frameId = tree.GetProperty("frameTree").GetProperty("frame").GetProperty("id").GetString();
            var world = await Call("Page.createIsolatedWorld",new {frameId,worldName="MuseTeamDiscussion"});
            request["contextId"] = world.GetProperty("executionContextId").GetInt32();
        }
        var result = await Call("Runtime.evaluate",request);
        if (result.TryGetProperty("exceptionDetails",out _) || !IsMuse(CoreWebView2.Source))
            throw new InvalidOperationException();
        return result.GetProperty("result").GetProperty("value").Deserialize<T>(Json)!;
    }
    public async Task<Reading?> Read() {
        if (reading || !Ready) return null;
        reading=true;
        try {
            for(int i=0;i<3 && Ready;i++) {
                await Task.Delay(i==0 ? 350 : 1500);
                var r = await Evaluate<Reading>("(async()=>location.origin==='https://muse.ai' ? await window.__deckReadQuota?.() || {} : {})()",false);
                if (r.Login || r.Data!=null) return r;
            }
        } catch { /* Preserve last known usage during login, failure or navigation. */ }
        finally { reading=false; }
        return null;
    }
    record Result(string State, string? Path, string? Text);
    async Task<Result> Step(string operation, CancellationToken ct, string jobId="", string promptText="") {
        ct.ThrowIfCancellationRequested();
        bool wasDraft = new[]{"/new","/draft","/new-chat","/new_chat"}.Any(x=>path.EndsWith(x,StringComparison.Ordinal));
        var args = JsonSerializer.Serialize(new {operation, jobId, promptText, previous, expectedPath=path,
            wasDraft, boundThreadUrl=wasDraft ? "" : "https://muse.ai"+path});
        var code = "(async ({operation,jobId,promptText,previous,expectedPath,wasDraft,boundThreadUrl})=>{\n"
            + SideScript + "\n})(" + args + ")";
        var r = await Evaluate<Result>(code,true).WaitAsync(ct);
        if (r.State is "unsafe" or "login" or "failed") throw new InvalidOperationException(r.State);
        return r;
    }
    public async Task Prepare(CancellationToken ct) {
        string? candidate=null;
        for(int i=0;i<85;i++) {
            await Task.Delay(400,ct);
            var r=await Step("prepare",ct);
            if (r.State=="ready" && r.Path!=null && candidate==r.Path) { path=r.Path; return; }
            candidate=r.State=="ready"?r.Path:null;
        }
        throw new TimeoutException();
    }
    public async Task<string> Reply(string job,string prompt,CancellationToken ct) {
        if ((await Step("compose",ct,job,prompt)).State!="written") throw new InvalidOperationException();
        for(int i=0;i<18;i++) {
            await Task.Delay(250,ct);
            if ((await Step("send",ct,job,prompt)).State=="sent") {
                for(int n=0;n<240;n++) {
                    await Task.Delay(1000,ct);
                    var r=await Step("poll",ct,job);
                    if (r.State=="done" && r.Path!=null && !string.IsNullOrWhiteSpace(r.Text)) {
                        previous=job; path=r.Path; return r.Text;
                    }
                }
                break;
            }
        }
        throw new TimeoutException();
    }
}
