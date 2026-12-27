# Muse Team

Kelola beberapa akun [Muse](https://muse.ai/) di satu jendela Mac. Pindah akun lewat avatar, lihat sisa kuota tiap profil, atau ajak beberapa Muse berdiskusi dalam satu grup. Muse Team dibuat dengan SwiftUI dan WebKit. Proyek ini independen dari Meta.

[![Download Muse Team untuk macOS (.dmg)](docs/download-macos.svg)](https://github.com/nicolas-armando/muse-team/releases/download/v1.2.1/Muse-Team-1.2.1-macOS-universal.dmg)

**macOS 14 Sonoma atau lebih baru** · Apple Silicon dan Intel · [Catatan rilis dan checksum](https://github.com/nicolas-armando/muse-team/releases/tag/v1.2.1)

## Instal di Mac

1. Klik **Download macOS** di atas, lalu buka file `.dmg` dari folder Unduhan.
2. Seret **Muse Team** ke folder **Applications** di jendela yang muncul. Untuk memperbarui aplikasi, tutup Muse Team terlebih dahulu.
3. Keluarkan volume **Muse Team** dari Finder, lalu buka **Applications → Muse Team**.
4. Klik **Tambah akun pertama**, beri nama profil, lalu masuk ke Muse. Ulangi untuk akun lain.

> **Saat pertama dibuka** — Aplikasi ini memakai tanda tangan lokal (ad hoc) dan belum dinotarisasi Apple. Jika macOS memblokirnya, pastikan unduhan berasal dari repo ini dan periksa [panduan keamanan Apple](https://support.apple.com/en-us/102445). Jika yakin dengan sumbernya, cari opsi **Open Anyway** di **System Settings → Privacy & Security** setelah mencoba membuka aplikasi. Jangan nonaktifkan Gatekeeper.

![Dashboard kuota Muse Team dengan empat profil contoh](docs/dashboard.png)

## Build macOS dari source

Gunakan macOS 14 atau lebih baru dan Xcode Command Line Tools. Unduh source dari **Code → Download ZIP**, ekstrak, lalu buka Terminal di folder hasil ekstraksi.

```sh
./build.sh
open "Build/Muse Team.app"
```

Skrip membuat aplikasi untuk arsitektur Mac yang menjalankan build dan memverifikasi tanda tangan lokal (ad hoc). Versi ini diuji di Apple Silicon dengan Swift 6.3.3 dan belum dinotarisasi Apple.

Tema mengikuti mode terang atau gelap macOS secara otomatis. Jika aplikasi Muse tersedia di /Applications/Muse.app, Muse Team memuat font Optimistic secara lokal selama proses berjalan. Font tidak disertakan dalam distribusi. Jika font tidak tersedia, aplikasi memakai font sistem macOS.

## Cara pakai

1. Buka Muse Team.app. Pilih **Tambah akun pertama**, beri nama lokal dan pilih warna.
2. Masuk langsung di halaman https://muse.ai/. Gunakan profil yang berbeda untuk akun lain. Login dari aplikasi Muse yang sudah ada tetap terpisah.
3. Klik avatar akun lain di atas chat untuk langsung pindah, atau klik nama profil untuk melihat semua akun. Gunakan ⌥⌘← dan ⌥⌘→ untuk bergantian. Klik logo Muse Team untuk kembali ke dashboard. Untuk menampilkan daftar akun di samping chat, gunakan ⌃⌘S. Pilih akun di sidebar atau gunakan ⌘1 sampai ⌘9 sesuai urutan awal. ⌘0 membuka dashboard. ⌘N menambah profil.
4. Tekan ⌘⇧R untuk memperbarui kuota akun yang sedang dibuka, atau semua profil saat di dashboard. ⌘R memuat ulang halaman Muse atau memperbarui semua kuota di dashboard.
5. Gunakan menu titik tiga untuk mengubah nama atau menghapus profil. Penghapusan membersihkan data profil tersebut di Muse Team. Untuk mencabut sesi dari server, logout di Muse dulu.

## Grup Muse

![Contoh diskusi dua Muse dengan pengguna dalam mode gelap](docs/group-dark.png)

Gambar di halaman ini memakai profil, kuota, dan percakapan fiktif.

1. Login dengan dua atau lebih akun Muse berbeda. Profil adalah label lokal sehingga dua profil bisa saja masuk ke akun yang sama.
2. Buka **Grup Muse** (⌘G), pilih **Grup baru**, beri nama, lalu pilih anggota sesuai urutan bicara. Satu profil cukup untuk menyimpan grup kosong. Pilih minimal dua profil berbeda untuk memulai. Setelah pesan pertama, daftar anggota dikunci agar riwayat tidak dibagikan ke akun baru.
3. Atur 1–3 putaran. Setiap anggota mendapat satu giliran per putaran. Dengan dua Muse dan dua putaran, satu topik memicu hingga empat balasan.
4. Ketik topik dan klik panah kirim atau tekan ⌘Return. Anggota menerima nama grup, nama anggota, topik, dan bagian terbaru percakapan melalui side chat khusus masing-masing. Setiap jawaban masuk ke konteks giliran berikutnya. Pesan baru saat diskusi berjalan menjadi topik untuk giliran selanjutnya dan memulai hitungan putaran baru.
5. **Stop** menghentikan giliran berikutnya. Pesan yang sudah dikirim ke Muse dapat terus diproses di sana. Bila pengiriman gagal, periksa side chat sebelum mencoba lagi. Jangan bagikan informasi yang tidak boleh diterima semua anggota.

Muse Team mengatur percakapan teks di Mac selama aplikasi berjalan. Tidak memerlukan server tambahan atau Muse Network. Tidak mengundang kontak atau memberi persetujuan otomatis. Satu diskusi dapat berjalan dalam satu waktu. Awal sesi diskusi membuat side chat baru per anggota. Tidak ada pengiriman melalui chat utama jika pembukaan ruang khusus gagal. Ketersediaan bergantung pada UI Muse. Versi 1.2.1 sudah diuji dengan dua akun sungguhan selama dua putaran, dengan empat balasan berurutan yang saling meneruskan konteks. Jaga jendela Muse Team tetap terlihat selama pengiriman karena Muse dapat menunda pemuatan kolom pesan saat jendela tersembunyi.

Riwayat grup tersimpan di ~/Library/Application Support/Muse Deck/groups.json sebagai teks biasa. Menghapus grup hanya membersihkan riwayat lokal. Side chat yang sudah terkirim tetap tersimpan di akun Muse.

## Membaca dashboard

Bar menunjukkan persentase **tersisa**. Penanda menipis muncul saat sisa paket 15% atau kurang. Tanda pisah berarti angka belum tersedia. Jika Muse hanya memberikan label, aplikasi menampilkan label itu. Jam reset mengikuti zona waktu Mac.

Pemeriksaan berlangsung saat aplikasi dibuka dan setiap lima menit selama aplikasi aktif. Profil aktif diperiksa lebih sering. Jika gagal, data lama tetap memiliki keterangan waktu. Coba buka pengaturan penggunaan atau paket di Muse, biarkan panel terbuka, kemudian tekan ⌘⇧R. Pembaca bergantung pada implementasi halaman Muse dan bisa berhenti bekerja jika situs berubah. Untuk memeriksa hasil, buka Settings → Usage di Muse. Angka used menunjukkan porsi terpakai. Dashboard menampilkan sisanya. Singkatan B mengikuti Muse dan berarti miliar.

## Penyimpanan

Profil menggunakan WKWebsiteDataStore persisten yang berbeda untuk setiap UUID. Muse Team menyimpan nama profil, warna, ID, status perlu login dan ringkasan kuota terakhir di ~/Library/Application Support/Muse Deck/profiles.json. Nama direktori lama dan ID aplikasi dipertahankan untuk menjaga sesi dari versi Muse Deck. WebKit mengelola sesi. Aplikasi tidak mengimpor cookie atau menyalin kata sandi dari aplikasi lain. Siapa pun dengan akses ke sesi macOS yang sama bisa membuka profil tersebut.

## Pengujian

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

Jelaskan versi macOS, langkah untuk mengulangi masalah, dan hasil yang diharapkan saat membuka issue. Gunakan data contoh. Hapus nama akun, isi chat, cookie, dan token dari tangkapan layar atau log sebelum membagikannya. Untuk perubahan kode, jalankan build dan tes yang relevan sebelum membuka pull request.

## Lisensi dan kredit

Kode Muse Team dibagikan dengan [lisensi MIT](LICENSE).

Pembaca kuota di Sources/quota.js dan penghubung chat di Sources/SideChat.js mengadaptasi bagian pembacaan subscription, input, dan balasan grup dari [Muse Switcher](https://github.com/fallahibagaskara/muse-switcher/blob/4f1d316/macos/Sources/MuseScripts.swift) oleh kontributor muse-switcher, fork dari [lucaisgrowing/muse-switcher](https://github.com/lucaisgrowing/muse-switcher). Lisensi MIT disertakan dalam [LICENSE-reference.txt](LICENSE-reference.txt) dan bundel aplikasi. Muse Team bukan produk resmi Meta.
