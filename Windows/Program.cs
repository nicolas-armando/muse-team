using System.IO;
using System.Windows;
using Microsoft.Web.WebView2.Core;

namespace MuseTeam;
partial class Shell : Window {
    static readonly string log = Path.Combine(Path.GetTempPath(),"MuseTeam-test.txt");
    static void Log(string msg) => File.AppendAllText(log,msg+Environment.NewLine);
    [STAThread]
    static int Main(string[] args) {
        bool test=args.SequenceEqual(["--self-test"]);
        string root=test ? Path.Combine(Path.GetTempPath(),Guid.NewGuid().ToString())
            : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Muse Team");
        if (test) File.WriteAllText(log,"Starting self-test\n");
        using var single=new Mutex(true, "Local\\MuseTeam-"+(test?"Test":"Desktop"),out bool taken);
        if(!taken) return 0;
        try {
            var app=new Application { ThemeMode=ThemeMode.System };
            _=CoreWebView2Environment.GetAvailableBrowserVersionString();
            var window=new Shell(root);
            if(test) window.Loaded+=async (_,_)=>{
                try { await window.Test(); app.Shutdown(0); }
                catch(Exception ex) { Log(ex.ToString()); app.Shutdown(1); }
            };
            return app.Run(window);
        } catch(Exception ex) {
            if(test) Log(ex.ToString());
            else MessageBox.Show(ex is WebView2RuntimeNotFoundException
                ? "Instal Microsoft Edge WebView2 Runtime dari situs Microsoft, lalu buka ulang Muse Team."
                : "Muse Team gagal dibuka. Periksa folder data lokal. Data asli dipertahankan.","Muse Team");
            return 1;
        }
    }
}
