using System.IO;
using System.Windows.Controls;
using Microsoft.Web.WebView2.Core;

namespace MuseTeam;
partial class Shell {
    public async Task Test() {
        void Check(bool condition,string message) {
            if(!condition) throw new Exception(message);
            Log("PASS " + message);
        }
        Check(!Browser.IsMuse("https://muse.ai.example.org") && !Browser.IsMuse("http://muse.ai"),"Origin checks");
        var a = new Account(Guid.NewGuid(),"Alpha");
        var b = new Account(Guid.NewGuid(),"Beta");
        state.Accounts.AddRange([a,b]);
        var room=new Room("Demo",[a.Id,b.Id],1);
        state.Rooms.Add(room);
        state.Save(root);
        Check(State.Load(root).Accounts.Count==2,"State");
        Home();
        var envA = await EnvironmentFor(a);
        var envB = await EnvironmentFor(b);
        var first = new Browser();
        var other = new Browser();
        var side = new Browser();
        try {
            foreach (var w in new[]{first,other,side}) MountSide(w);
            const string settings="<html><body><div role='dialog'>Free plan<br>24% used</div></body></html>";
            await first.Start(envA,false,settings);
            await other.Start(envB,false,settings);
            await first.CoreWebView2.ExecuteScriptAsync("localStorage.setItem('example','alpha')");
            Check(await other.CoreWebView2.ExecuteScriptAsync("localStorage.getItem('example')")=="null","Separate profiles");
            Check((await first.Read())?.Data?.Left==76,"Quota");
            var html=File.ReadAllText(Path.Combine(AppContext.BaseDirectory,"Fixture.html"));
            await side.Start(envA,true,html);
            Check(await side.CoreWebView2.ExecuteScriptAsync("localStorage.getItem('example')")=="\"alpha\"","Side chat profile binding");
            using var limit = new CancellationTokenSource(TimeSpan.FromSeconds(50));
            bool blocked=false;
            try { await side.Reply("MT-test","never send",limit.Token); }
            catch(InvalidOperationException ex) when(ex.Message=="unsafe") { blocked=true; }
            Check(blocked,"Reject main chat");
            await side.Prepare(limit.Token);
            for(int i=0;i<2;i++) {
                var job="MT-demo"+i;
                string prompt=room.Prompt(job,"Alpha",["Alpha","Beta"],1,"Ada ide baru?");
                if(i==1) Check(prompt.Contains("Balasan simulasi"),"Previous reply included");
                var reply=await side.Reply(job,prompt,limit.Token);
                Check(reply.StartsWith("Balasan simulasi") && !reply.Contains("DO NOT SHARE"),"Isolated reply "+i);
                room.Turns.Add(new("Alpha",reply,false));
            }
            OpenRoom(room);
        } finally {
            foreach(var w in new[]{side,first,other}) w.CloseView();
        }
    }
}
