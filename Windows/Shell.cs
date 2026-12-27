using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Threading;
using Microsoft.Web.WebView2.Core;

namespace MuseTeam;
partial class Shell {
    readonly string root;
    readonly State state;
    readonly StackPanel nav=new();
    readonly Grid content=new(), browsers=new();
    readonly Canvas staging=new() { ClipToBounds=true, IsHitTestVisible=false };
    readonly TextBlock status=Text("",12);
    readonly Dictionary<Guid,Browser> tabs=[];
    readonly Dictionary<Guid,Task<CoreWebView2Environment>> sessions=[];
    readonly DispatcherTimer timer=new() { Interval=TimeSpan.FromMinutes(5) };
    readonly static Brush Blue=new SolidColorBrush(Color.FromRgb(15,101,230));
    Guid? selected;
    bool home=true, closed;
    Room? visibleRoom;
    Task<CoreWebView2Environment> EnvironmentFor(Account a) {
        if(!sessions.TryGetValue(a.Id,out var task)) {
            task=CoreWebView2Environment.CreateAsync(null,Path.Combine(root,"Profiles",a.Id.ToString("N")));
            sessions.Add(a.Id,task);
        }
        return task;
    }
    void MountSide(Browser web) {
        web.Width=1200; web.Height=800;
        KeyboardNavigation.SetIsTabStop(web,false); web.Focusable=false;
        Canvas.SetLeft(web,-1500); staging.Children.Add(web);
    }
    static TextBlock Text(string s,double size=14,bool bold=false) => new() {
        Text=s, FontSize=size, FontWeight=bold?FontWeights.SemiBold:FontWeights.Normal,
        Margin=new Thickness(4,4,4,6),TextWrapping=TextWrapping.Wrap,VerticalAlignment=VerticalAlignment.Center
    };
    static Button Btn(string label,Action action,bool primary=false) {
        var b=new Button { Content=Text(label,14,true), Padding=new Thickness(9,2,9,2),
            Margin=new Thickness(3),HorizontalContentAlignment=HorizontalAlignment.Left,
            Cursor=Cursors.Hand,MinHeight=36 };
        if(primary) { b.Background=Blue; b.Foreground=Brushes.White; b.BorderBrush=Blue; }
        b.Click+=(_,_)=>action(); return b;
    }
    static StackPanel Stack(bool horizontal,params UIElement[] children) {
        var panel=new StackPanel { Orientation=horizontal ? Orientation.Horizontal : Orientation.Vertical };
        foreach(var child in children) panel.Children.Add(child);
        return panel;
    }
    static Border Card(UIElement child) => new() {
        Child=child, CornerRadius=new CornerRadius(16),Padding=new Thickness(17),Margin=new Thickness(5),
        BorderBrush=new SolidColorBrush(Color.FromArgb(55,106,144,192)),BorderThickness=new Thickness(1),
        Background=new SolidColorBrush(Color.FromArgb(14,86,153,247))
    };
    static ScrollViewer Scroll(UIElement child)=>new() { Content=child, VerticalScrollBarVisibility=ScrollBarVisibility.Auto, HorizontalScrollBarVisibility=ScrollBarVisibility.Disabled };
    static void DockAt(DockPanel p,UIElement c,Dock d) { DockPanel.SetDock(c,d); p.Children.Add(c); }
    void Save() {
        try { state.Save(root); }
        catch { status.Text="Gagal menyimpan perubahan. Periksa ruang disk."; }
    }
    public Shell(string folder) {
        root=folder; state=State.Load(root);
        Title="Muse Team"; Width=1180; Height=795; MinWidth=900; MinHeight=620;
        WindowStartupLocation=WindowStartupLocation.CenterScreen;
        FontFamily=new FontFamily("Segoe UI Variable Text, Segoe UI");
        var layout=new DockPanel();
        var side=new DockPanel{Margin=new Thickness(14)};
        DockAt(side,Stack(false,Text("Muse Team",23,true),Text("RUANG KERJA",11)),Dock.Top);
        DockAt(side,status,Dock.Bottom);
        side.Children.Add(Scroll(nav));
        DockAt(layout,new Border { Width=228,Child=side,Background=new SolidColorBrush(Color.FromArgb(22,36,131,255)) },Dock.Left);
        var layers=new Grid();
        layers.Children.Add(staging); layers.Children.Add(browsers); layers.Children.Add(content);
        layout.Children.Add(layers); Content=layout;
        PreviewKeyDown+=(_,e)=>{
            if(Keyboard.Modifiers!=ModifierKeys.Control) return;
            if(e.Key==Key.D0) Home();
            else if(e.Key==Key.N) EditAccount();
            else if(e.Key==Key.G) Groups();
            else if(e.Key==Key.R) Refresh();
            else if((int)e.Key>=(int)Key.D1 && (int)e.Key<=(int)Key.D9 && (int)e.Key-(int)Key.D1<state.Accounts.Count)
                Open(state.Accounts[(int)e.Key-(int)Key.D1]);
            else return;
            e.Handled=true;
        };
        Home();
        timer.Tick+=(_,_)=>Refresh();
        Loaded+=(_,_)=>{timer.Start(); Refresh();};
        Closed+=(_,_)=>{
            closed=true; timer.Stop(); run?.Cancel();
            foreach(var tab in tabs.Values) tab.CloseView();
        };
    }
    void Navigation() {
        nav.Children.Clear();
        nav.Children.Add(Btn("Kuota akun",Home,home));
        nav.Children.Add(Btn("Grup Muse",Groups,!home && selected==null));
        var title=Text("AKUN",11); title.Margin=new Thickness(6,25,4,8); nav.Children.Add(title);
        foreach(var a in state.Accounts) {
            var b=Btn(a.Name,()=>Open(a),selected==a.Id);
            b.ToolTip=a.Summary;
            nav.Children.Add(b);
        }
        nav.Children.Add(Btn("＋  Tambah akun",()=>EditAccount()));
    }
    void Display(UIElement? page,Account? active=null,Room? room=null,bool dashboard=false) {
        selected=active?.Id; home=dashboard; visibleRoom=room;
        content.Children.Clear();
        content.Visibility=active==null?Visibility.Visible:Visibility.Collapsed;
        if(page!=null) content.Children.Add(page);
        foreach(var (id,tab) in tabs) tab.Visibility=selected==id?Visibility.Visible:Visibility.Collapsed;
        Navigation();
    }
    void Home() {
        var cards=new WrapPanel();
        foreach(var a in state.Accounts) {
            var q=a.Usage;
            var bar=new ProgressBar { Value=q?.Left??0, Height=7, Margin=new Thickness(5,9,5,12),
                Foreground=q?.Left<=15?Brushes.DarkOrange:Blue,Visibility=q?.Left==null?Visibility.Collapsed:Visibility.Visible };
            var body=Stack(false,Text(a.Name,20,true),Text(q?.Plan??"Muse",13),
                Text(a.Summary,23,true),bar);
            if(q?.Extra is double val) body.Children.Add(Text($"Token tambahan · {val:0.#}% tersisa",13));
            if(!string.IsNullOrWhiteSpace(q?.ExtraText)) body.Children.Add(Text(q.ExtraText,12));
            if(q?.Reset is >1000000000 and <10000000000)
                body.Children.Add(Text($"Reset {DateTimeOffset.FromUnixTimeSeconds((long)q.Reset).LocalDateTime:dd MMM, HH:mm}",13));
            if(a.Updated!=null) body.Children.Add(Text($"Diperbarui {a.Updated:dd MMM, HH:mm}",12));
            body.Children.Add(Stack(true,Btn(a.Login?"Masuk":"Buka Muse",()=>Open(a),true),
                Btn("Edit",()=>EditAccount(a)), Btn("Hapus",()=>Remove(a))));
            var card=Card(body); card.Width=299; cards.Children.Add(card);
        }
        var header=Stack(true,Text("Kuota akun    ",28,true),Btn("Perbarui",Refresh),Btn("＋  Tambah akun",()=>EditAccount(),true));
        var bodyPanel=Stack(false,header,Text("Sisa kuota setiap profil Muse di perangkat ini."),cards);
        if(state.Accounts.Count==0)
            bodyPanel.Children.Add(Card(Stack(false,Text("Selamat datang di Muse Team",23,true),
                Text("Tambahkan profil pertama dan masuk ke Muse. Setiap profil menyimpan sesi terpisah di PC ini."),
                Btn("Tambah akun pertama",()=>EditAccount(),true))));
        bodyPanel.Margin=new Thickness(28);
        Display(Scroll(bodyPanel),dashboard:true);
    }
    bool Dialog(string title,StackPanel body,Func<bool> accept) {
        var w=new Window { Owner=this,Title=title,Width=415,SizeToContent=SizeToContent.Height,
            MaxHeight=560,WindowStartupLocation=WindowStartupLocation.CenterOwner,ResizeMode=ResizeMode.NoResize };
        body.Margin=new Thickness(22);
        var ok=Btn("Simpan",()=>{if(accept()) w.DialogResult=true;},true); ok.IsDefault=true;
        body.Children.Add(Stack(true,ok,Btn("Batal",w.Close)));
        w.Content=Scroll(body);
        return w.ShowDialog()==true;
    }
    void EditAccount(Account? a=null) {
        var name=new TextBox { Text=a?.Name??"",MaxLength=35,Margin=new Thickness(3) };
        name.Loaded+=(_,_)=>name.Focus();
        if(!Dialog("Profil Muse",Stack(false,Text("Nama profil",19,true),name),()=>{
            if(name.Text.Trim().Length>0 && !state.Accounts.Any(x=>x!=a && string.Equals(x.Name,name.Text.Trim(),StringComparison.OrdinalIgnoreCase))) return true;
            MessageBox.Show("Gunakan nama yang unik dan tidak kosong."); return false;
        })) return;
        var profile=a==null?new Account(Guid.NewGuid(),name.Text.Trim()):a with {Name=name.Text.Trim()};
        if(a==null) state.Accounts.Add(profile); else state.Accounts[state.Accounts.IndexOf(a)]=profile;
        Save(); if(a==null) Open(profile); else Home();
    }
    async void Remove(Account a) {
        if(state.Rooms.Any(r=>r.Members.Contains(a.Id))) { MessageBox.Show("Hapus grup yang memakai profil ini terlebih dahulu."); return; }
        if(MessageBox.Show($"Hapus profil dan data sesi lokal {a.Name}? Riwayat di Muse tidak dihapus.","Hapus profil",MessageBoxButton.YesNo)!=MessageBoxResult.Yes) return;
        try {
            if(!tabs.TryGetValue(a.Id,out var web) || !web.Ready) {
                MessageBox.Show("Tunggu profil selesai dimuat lalu coba lagi."); return;
            }
            await web.CoreWebView2.Profile.ClearBrowsingDataAsync();
            web.CloseView(); browsers.Children.Remove(web); tabs.Remove(a.Id); sessions.Remove(a.Id);
            state.Accounts.RemoveAll(x=>x.Id==a.Id); Save(); Home();
        } catch { MessageBox.Show("Gagal membersihkan sesi. Coba lagi."); }
    }
    void Open(Account a) { Display(null,a); _=Load(a); }
    void Refresh() { foreach(var a in state.Accounts.ToArray()) _=Load(a); }
    async Task Load(Account a) {
        if(tabs.TryGetValue(a.Id,out var current)) { await Read(a.Id,current); return; }
        var web=new Browser {Visibility=selected==a.Id?Visibility.Visible:Visibility.Collapsed};
        tabs.Add(a.Id,web); browsers.Children.Add(web);
        web.NavigationCompleted+=async (_,_)=>await Read(a.Id,web);
        web.CoreWebView2InitializationCompleted+=(_,_)=>{
            if(web.CoreWebView2!=null) web.CoreWebView2.SourceChanged+=(_,_)=>{ if(selected==a.Id) status.Text=web.Source?.Host??""; };
        };
        try {
            await web.Start(await EnvironmentFor(a),false);
            await Read(a.Id,web);
        } catch {
            if(closed) return;
            if(tabs.GetValueOrDefault(a.Id)==web) {
                web.CloseView(); tabs.Remove(a.Id); browsers.Children.Remove(web); sessions.Remove(a.Id);
                if(selected==a.Id) Home();
                status.Text="Gagal membuka Muse. Periksa koneksi dan coba lagi.";
            }
        }
    }
    async Task Read(Guid id,Browser web) {
        var result=await web.Read();
        if(closed || result==null || tabs.GetValueOrDefault(id)!=web) return;
        var a=state.Accounts.FirstOrDefault(x=>x.Id==id);
        if(a==null) return;
        a.Login=result.Login; a.Usage=result.Login?null:result.Data; a.Updated=DateTime.Now;
        Save(); if(home) Home(); else Navigation();
    }
}
