# Muse Team

Kelola beberapa akun [Muse](https://muse.ai/) di satu jendela. Pindah akun lewat avatar atau panel samping, lihat sisa kuota tiap profil, atau ajak beberapa Muse berdiskusi dalam satu grup. Versi Mac memakai SwiftUI dan WebKit. Versi Windows memakai WPF dan WebView2. Proyek ini independen dari Meta.

[![Download Muse Team untuk macOS (.dmg)](docs/download-macos.svg)](https://github.com/nicolas-armando/muse-team/releases/download/v1.2.1/Muse-Team-1.2.1-macOS-universal.dmg)
[![Download Muse Team untuk Windows x64 (.exe), versi pratinjau](docs/download-windows.svg)](https://github.com/nicolas-armando/muse-team/releases/download/v1.2.1-windows-preview.1/Muse-Team-1.2.1-Windows-x64-Setup.exe)

**macOS 14 Sonoma atau lebih baru** · Apple Silicon dan Intel · [Catatan rilis dan checksum](https://github.com/nicolas-armando/muse-team/releases/tag/v1.2.1)

**Windows x64** · Windows 10 (versi 2004 ke atas) atau Windows 11 · [Pratinjau dan checksum](https://github.com/nicolas-armando/muse-team/releases/tag/v1.2.1-windows-preview.1)

## Instal di Mac

1. Klik **Download macOS** di atas, lalu buka file `.dmg` dari folder Unduhan.
2. Seret **Muse Team** ke folder **Applications** di jendela yang muncul. Untuk memperbarui aplikasi, tutup Muse Team terlebih dahulu.
3. Keluarkan volume **Muse Team** dari Finder, lalu buka **Applications → Muse Team**.
4. Klik **Tambah akun pertama**, beri nama profil, lalu masuk ke Muse. Ulangi untuk akun lain.

> **Saat pertama dibuka** — Aplikasi ini memakai tanda tangan lokal (ad hoc) dan belum dinotarisasi Apple. Jika macOS memblokirnya, pastikan unduhan berasal dari repo ini dan periksa [panduan keamanan Apple](https://support.apple.com/en-us/102445). Jika yakin dengan sumbernya, cari opsi **Open Anyway** di **System Settings → Privacy & Security** setelah mencoba membuka aplikasi. Jangan nonaktifkan Gatekeeper.

## Instal di Windows

1. Klik **Download Windows** di atas dan buka `Muse-Team-1.2.1-Windows-x64-Setup.exe`.
2. Ikuti petunjuk instalasi untuk akun Windows saat ini. Buka **Muse Team** dari menu **Start**.
3. Jika WebView2 belum tersedia, instal [Microsoft Edge WebView2 Evergreen Runtime](https://developer.microsoft.com/microsoft-edge/webview2/#download) lalu buka kembali Muse Team. Installer sudah menyertakan runtime .NET.
4. Pilih **Tambah akun pertama**, beri nama profil, lalu masuk langsung ke Muse. Klik nama profil di panel kiri untuk pindah akun.

> **Pratinjau Windows** — Installer belum ditandatangani dengan sertifikat penerbit. Jika SmartScreen menampilkan peringatan, periksa asal file dan cocokkan SHA-256 dengan catatan rilis. Jangan nonaktifkan perlindungan Windows. [Tes otomatis](https://github.com/nicolas-armando/muse-team/actions/runs/52116089319) memakai profil dan balasan simulasi. Login dan grup dengan akun Muse asli di Windows belum diuji.

**Pintasan Windows** · Ctrl+N menambah akun, Ctrl+1 sampai Ctrl+9 membuka profil, Ctrl+0 ke dashboard, Ctrl+R memperbarui kuota, Ctrl+G membuka grup, dan Ctrl+Enter mengirim pesan grup.

**Data Windows** · Setiap profil memiliki folder WebView2 tersendiri di `%LOCALAPPDATA%\Muse Team\Profiles`. Nama profil, ringkasan kuota, dan riwayat grup disimpan sebagai teks biasa di `%LOCALAPPDATA%\Muse Team\state.json`. Uninstall mempertahankan data lokal. Diskusi mengirim topik dan riwayat grup terbaru ke side chat anggota serta menggunakan kuota mereka.

![Dashboard kuota Muse Team di Mac dengan empat profil contoh](docs/dashboard.png)

## Build macOS dari source

Gunakan macOS 14 atau lebih baru dan Xcode Command Line Tools. Unduh source dari **Code → Download ZIP**, ekstrak, lalu buka Terminal di folder hasil ekstraksi.

```sh
./build.sh
open "Build/Muse Team.app"
```

Skrip membuat aplikasi untuk arsitektur Mac yang menjalankan build dan memverifikasi tanda tangan lokal (ad hoc). Versi ini diuji di Apple Silicon dengan Swift 6.3.3 dan belum dinotarisasi Apple.

Tema mengikuti mode terang atau gelap macOS secara otomatis. Jika aplikasi Muse tersedia di /Applications/Muse.app, Muse Team memuat font Optimistic secara lokal selama proses berjalan. Font tidak disertakan dalam distribusi. Jika font tidak tersedia, aplikasi memakai font sistem macOS.

## Build Windows dari source

Di Windows x64 dengan .NET SDK 10, jalankan dari folder repo.

```powershell
dotnet publish Windows/MuseTeam.csproj -c Release -o Windows/out/app
.\Windows\out\app\MuseTeam.exe
```

Untuk membuat dan menguji installer, lihat [workflow Windows](.github/workflows/windows.yml) serta [skrip build](Windows/Build.ps1). Pengujian memakai data fiktif di folder sementara.

## Cara pakai di Mac

1. Buka Muse Team.app. Pilih **Tambah akun pertama**, beri nama lokal dan pilih warna.
2. Masuk langsung di halaman https://muse.ai/. Gunakan profil yang berbeda untuk akun lain. Login dari aplikasi Muse yang sudah ada tetap terpisah.
3. Klik avatar akun lain di atas chat untuk langsung pindah, atau klik nama profil untuk melihat semua akun. Gunakan ⌥⌘← dan ⌥⌘→ untuk bergantian. Klik logo Muse Team untuk kembali ke dashboard. Untuk menampilkan daftar akun di samping chat, gunakan ⌃⌘S. Pilih akun di sidebar atau gunakan ⌘1 sampai ⌘9 sesuai urutan awal. ⌘0 membuka dashboard. ⌘N menambah profil.
4. Tekan ⌘⇧R untuk memperbarui kuota akun yang sedang dibuka, atau semua profil saat di dashboard. ⌘R memuat ulang halaman Muse atau memperbarui semua kuota di dashboard.
5. Gunakan menu titik tiga untuk mengubah nama atau menghapus profil. Penghapusan membersihkan data profil tersebut di Muse Team. Untuk mencabut sesi dari server, logout di Muse dulu.

## Grup Muse

![Contoh diskusi dua Muse dengan pengguna dalam mode gelap](docs/group-dark.png)

Gambar di halaman ini memakai profil, kuota, dan percakapan fiktif.

1. Login dengan dua atau lebih akun Muse berbeda. Profil adalah label lokal sehingga dua profil bisa saja masuk ke akun yang sama.
2. Buka **Grup Muse** (⌘G di Mac, Ctrl+G di Windows), pilih **Grup baru**, beri nama, lalu pilih anggota sesuai urutan bicara. Satu profil cukup untuk menyimpan grup kosong. Pilih minimal dua profil berbeda untuk memulai. Setelah pesan pertama, daftar anggota dikunci agar riwayat tidak dibagikan ke akun baru.
3. Atur 1–3 putaran. Setiap anggota mendapat satu giliran per putaran. Dengan dua Muse dan dua putaran, satu topik memicu hingga empat balasan.
4. Ketik topik dan klik panah kirim atau tekan ⌘Return di Mac atau Ctrl+Enter di Windows. Anggota menerima nama grup, nama anggota, topik, dan bagian terbaru percakapan melalui side chat khusus masing-masing. Setiap jawaban masuk ke konteks giliran berikutnya. Pesan baru saat diskusi berjalan menjadi topik untuk giliran selanjutnya dan memulai hitungan putaran baru.
5. **Stop** menghentikan giliran berikutnya. Pesan yang sudah dikirim ke Muse dapat terus diproses di sana. Bila pengiriman gagal, periksa side chat sebelum mencoba lagi. Jangan bagikan informasi yang tidak boleh diterima semua anggota.

Muse Team mengatur percakapan teks di perangkat selama aplikasi berjalan. Tidak memerlukan server tambahan atau Muse Network. Tidak mengundang kontak atau memberi persetujuan otomatis. Satu diskusi dapat berjalan dalam satu waktu. Awal sesi diskusi membuat side chat baru per anggota. Tidak ada pengiriman melalui chat utama jika pembukaan ruang khusus gagal. Ketersediaan bergantung pada UI Muse. Versi macOS 1.2.1 sudah diuji dengan dua akun sungguhan selama dua putaran, dengan empat balasan berurutan yang saling meneruskan konteks. Jaga jendela Muse Team tetap terlihat selama pengiriman karena Muse dapat menunda pemuatan kolom pesan saat jendela tersembunyi.

Di Mac, riwayat grup tersimpan di `~/Library/Application Support/Muse Deck/groups.json` sebagai teks biasa. Menghapus grup hanya membersihkan riwayat lokal. Side chat yang sudah terkirim tetap tersimpan di akun Muse.

## Membaca dashboard

Bar menunjukkan persentase **tersisa**. Penanda menipis muncul saat sisa paket 15% atau kurang. Tanda pisah berarti angka belum tersedia. Jika Muse hanya memberikan label, aplikasi menampilkan label itu. Jam reset mengikuti zona waktu perangkat.

Pemeriksaan berlangsung saat aplikasi dibuka dan setiap lima menit selama aplikasi aktif. Di Mac, profil aktif diperiksa lebih sering. Jika gagal, data lama tetap memiliki keterangan waktu. Coba buka pengaturan penggunaan atau paket di Muse, biarkan panel terbuka, kemudian tekan ⌘⇧R di Mac atau Ctrl+R di Windows. Pembaca bergantung pada implementasi halaman Muse dan bisa berhenti bekerja jika situs berubah. Untuk memeriksa hasil, buka Settings → Usage di Muse. Angka used menunjukkan porsi terpakai. Dashboard menampilkan sisanya. Singkatan B mengikuti Muse dan berarti miliar.

## Penyimpanan di Mac

Profil menggunakan WKWebsiteDataStore persisten yang berbeda untuk setiap UUID. Muse Team menyimpan nama profil, warna, ID, status perlu login dan ringkasan kuota terakhir di ~/Library/Application Support/Muse Deck/profiles.json. Nama direktori lama dan ID aplikasi dipertahankan untuk menjaga sesi dari versi Muse Deck. WebKit mengelola sesi. Aplikasi tidak mengimpor cookie atau menyalin kata sandi dari aplikasi lain. Siapa pun dengan akses ke sesi macOS yang sama bisa membuka profil tersebut.

## Pengujian macOS

Tidak perlu instal dependensi npm. Untuk uji logika kuota, gunakan Node.js 22 atau lebih baru.

    node Tests/quota.test.cjs
    ./test-layout.sh
    ./build.sh Sources/{Model,Session,Groups}.swift Tests/Discussion.swift -o Build/Discussion
    Build/Discussion
    ./build.sh Sources/{Groups,Model,Session}.swift Tests/RenderHost.swift -o Build/RenderHost
    Build/RenderHost
    ./build.sh -parse-as-library Tests/SideChat.swift -o Build/SideChat
    Build/SideChat
    ./build.sh Sources/{Session,Model,Groups}.swift Tests/QuotaBridge.swift -o Build/Bridge
    Build/Bridge

Tes berikut mengakses halaman login resmi dengan profil sementara, tanpa login.

    ./build.sh Sources/{Session,Model,Groups}.swift Tests/Live.swift -o Build/Live
    Build/Live
    ./build.sh Sources/{Design,Dashboard,Model,Session,Workspace,Groups,GroupScreen}.swift Tests/Profiles.swift -o Build/Profiles
    Build/Profiles

## Kontribusi

Jelaskan versi sistem operasi, langkah untuk mengulangi masalah, dan hasil yang diharapkan saat membuka issue. Gunakan data contoh. Hapus nama akun, isi chat, cookie, dan token dari tangkapan layar atau log sebelum membagikannya. Untuk perubahan kode, jalankan build dan tes yang relevan sebelum membuka pull request.

## Lisensi dan kredit

Kode Muse Team dibagikan dengan [lisensi MIT](LICENSE).

Pembaca kuota di Sources/quota.js dan penghubung chat di Sources/SideChat.js mengadaptasi bagian pembacaan subscription, input, dan balasan grup dari [Muse Switcher](https://github.com/fallahibagaskara/muse-switcher/blob/4f1d316/macos/Sources/MuseScripts.swift) oleh kontributor muse-switcher, fork dari [lucaisgrowing/muse-switcher](https://github.com/lucaisgrowing/muse-switcher). Lisensi MIT disertakan dalam [LICENSE-reference.txt](LICENSE-reference.txt) dan bundel aplikasi. Muse Team bukan produk resmi Meta.
