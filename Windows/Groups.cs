using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

namespace MuseTeam;
partial class Shell {
    CancellationTokenSource? run;
    Room? running;
    bool accepting;
    readonly Dictionary<Room,string> drafts=[];
    readonly StackPanel messages=new();
    readonly ScrollViewer chat=Scroll(new StackPanel());
    readonly TextBlock progress=Text("",13);
    readonly TextBox input=new() { MaxLength=4000, MinHeight=44, MaxHeight=106, AcceptsReturn=true,
        TextWrapping=TextWrapping.Wrap, VerticalScrollBarVisibility=ScrollBarVisibility.Auto, Margin=new Thickness(4) };
    void Groups() {
        var rooms=Stack(false,Stack(true,Text("Grup Muse    ",28,true),Btn("＋  Grup baru",CreateRoom,true)),
            Text("Pilih grup untuk ikut diskusi. Setiap giliran menggunakan kuota anggota."));
        rooms.Margin=new Thickness(26);
        foreach(var room in state.Rooms) {
            var row=Stack(false,Text(room.Name,18,true),Text($"{room.Members.Count} anggota · {room.Rounds} putaran"),
                Stack(true,Btn("Buka grup",()=>OpenRoom(room),true),Btn("Hapus",()=>{
                    if(running==room) {MessageBox.Show("Hentikan diskusi terlebih dahulu.");return;}
                    if(MessageBox.Show("Hapus riwayat grup lokal? Side chat di Muse tetap ada.","Grup Muse",MessageBoxButton.YesNo)!=MessageBoxResult.Yes)return;
                    state.Rooms.Remove(room); drafts.Remove(room); Save(); Groups();
                })));
            rooms.Children.Add(Card(row));
        }
        Display(Scroll(rooms));
    }
    void CreateRoom() {
        var name=new TextBox { MaxLength=40 };
        var form=Stack(false,Text("Nama grup",17,true),name,Text("Pilih minimal dua akun berbeda, sesuai urutan bicara."));
        var members=new List<Guid>();
        foreach(var a in state.Accounts) {
            var pick=new CheckBox { Content=a.Name,Margin=new Thickness(4) };
            pick.Checked+=(_,_)=>members.Add(a.Id);
            pick.Unchecked+=(_,_)=>members.Remove(a.Id);
            form.Children.Add(pick);
        }
        var rounds=new ComboBox { ItemsSource=new[]{1,2,3}, SelectedIndex=0 };
        form.Children.Add(Text("Putaran per topik")); form.Children.Add(rounds);
        if(!Dialog("Grup baru",form,()=>{
            if(name.Text.Trim().Length>0 && members.Count>=2) return true;
            MessageBox.Show("Isi nama dan pilih minimal dua profil."); return false;
        }))return;
        var room=new Room(name.Text.Trim(),members,rounds.SelectedIndex+1);
        state.Rooms.Add(room); Save(); OpenRoom(room);
    }
    void OpenRoom(Room room) {
        var box=new DockPanel { Margin=new Thickness(20) };
        var names=room.Members.Select(id=>state.Accounts.FirstOrDefault(a=>a.Id==id)?.Name??"?");
        DockAt(box,Stack(false,Stack(true,Btn("← Grup",Groups),Text(room.Name,22,true)),
            Text(string.Join("  ·  ",names)+$"   /   {room.Rounds} putaran"),
            Text("Topik dan riwayat terbaru dikirim ke side chat setiap anggota. Riwayat grup disimpan di PC ini.",12)),Dock.Top);
        foreach(var item in new FrameworkElement[]{input,progress,chat}) {
            if(item.Parent is Panel parent) parent.Children.Remove(item);
        }
        var compose=new DockPanel();
        DockAt(compose,Btn("Kirim",()=>Send(room),true),Dock.Right);
        DockAt(compose,Btn("Stop",()=>{if(room==running) run?.Cancel();}),Dock.Right);
        compose.Children.Add(input);
        DockAt(box,compose,Dock.Bottom); DockAt(box,progress,Dock.Bottom);
        chat.Content=messages; box.Children.Add(chat);
        Display(box,room:room);
        input.TextChanged-=Edited;
        input.Text=drafts.GetValueOrDefault(room,"");
        input.TextChanged+=Edited;
        input.PreviewKeyDown-=KeySend; input.PreviewKeyDown+=KeySend;
        ShowTurns(room); input.Focus();
    }
    void Edited(object sender,TextChangedEventArgs e) {
        if(visibleRoom!=null) drafts[visibleRoom]=input.Text;
    }
    void KeySend(object sender,KeyEventArgs e) {
        if(e.Key==Key.Enter && Keyboard.Modifiers==ModifierKeys.Control && visibleRoom!=null) {
            e.Handled=true; Send(visibleRoom);
        }
    }
    void ShowTurns(Room room) {
        if(visibleRoom!=room)return;
        messages.Children.Clear();
        foreach(var t in room.Turns) {
            var label=Text(t.Name,13,true); var body=Text(t.Text,15);
            var bubble=Card(Stack(false,label,body));
            bubble.MaxWidth=550; bubble.Padding=new Thickness(11,5,11,7);
            bubble.HorizontalAlignment=t.Mine?HorizontalAlignment.Right:HorizontalAlignment.Left;
            if(t.Mine){ bubble.Background=Blue; label.Foreground=body.Foreground=Brushes.White; }
            else label.Foreground=new SolidColorBrush(Color.FromRgb(53,139,240));
            messages.Children.Add(bubble);
        }
        progress.Text=running==room?status.Text:"Ctrl + Enter untuk mengirim";
        chat.ScrollToEnd();
    }
    void Report(Room room,string msg) {
        status.Text=msg;
        if(visibleRoom==room)progress.Text=msg;
    }
    async void Send(Room room) {
        string topic=input.Text.Trim();
        if(topic.Length==0)return;
        if(running!=null) {
            if(room==running && accepting) {
                room.Turns.Add(new("Kamu",topic,true)); input.Clear(); Save(); ShowTurns(room);
            } else MessageBox.Show("Tunggu hingga grup siap atau diskusi lain selesai.");
            return;
        }
        var members=room.Members.Select(id=>state.Accounts.FirstOrDefault(a=>a.Id==id)).OfType<Account>().ToList();
        if(members.Count!=room.Members.Count || members.Count<2 || room.Rounds is <1 or >3
            || members.Any(a=>a.Login) || room.Members.Distinct().Count()!=members.Count) {
            MessageBox.Show("Periksa anggota dan pastikan semua profil sudah masuk ke Muse."); return;
        }
        using var stop=new CancellationTokenSource();
        var ct=stop.Token;
        run=stop; running=room;
        var channels=new List<Browser>();
        try {
            foreach(var member in members) {
                Report(room,"Menyiapkan side chat "+member.Name+"…");
                var w=new Browser(); channels.Add(w); MountSide(w);
                await w.Start(await EnvironmentFor(member).WaitAsync(ct),true).WaitAsync(ct);
                await w.Prepare(ct);
            }
            ct.ThrowIfCancellationRequested();
            room.Turns.Add(new("Kamu",topic,true)); Save();
            if(drafts.GetValueOrDefault(room)?.Trim()==topic) {
                drafts.Remove(room);
                if(visibleRoom==room) input.Clear();
            }
            accepting=true; ShowTurns(room);
            int count=0,index=0;
            while(count<members.Count*room.Rounds) {
                ct.ThrowIfCancellationRequested();
                var member=members[index];
                int round=count/members.Count+1;
                Report(room,$"Putaran {round}/{room.Rounds} · {member.Name} sedang menjawab…");
                int before=room.Turns.Count;
                string job="MT-"+Guid.NewGuid().ToString("N")[..12];
                string prompt=room.Prompt(job,member.Name,members.Select(x=>x.Name),round,topic);
                string reply=await channels[index].Reply(job,prompt,ct);
                ct.ThrowIfCancellationRequested();
                count++;
                if(room.Turns.Count!=before) { topic=room.Turns.Last(t=>t.Mine).Text; count=0; }
                room.Turns.Add(new(member.Name,reply,false)); Save(); ShowTurns(room);
                index=(index+1)%members.Count;
            }
            Report(room,"Diskusi selesai.");
        } catch(OperationCanceledException) { Report(room,"Diskusi dihentikan. Pesan terkirim masih bisa diproses."); }
        catch { Report(room,accepting?"Giliran gagal. Cek side chat sebelum mencoba lagi.":"Gagal membuka side chat. Periksa login. Belum ada pesan dikirim."); }
        finally {
            foreach(var web in channels){staging.Children.Remove(web); web.CloseView();}
            accepting=false; run=null; running=null;
        }
    }
}
