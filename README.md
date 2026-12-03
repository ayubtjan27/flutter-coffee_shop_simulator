# Coffee Shop Simulator

Aplikasi simulasi kedai kopi berbasis Flutter untuk Android (dan target lain yang didukung Flutter).

## Download APK

Unduh file APK Android terbaru melalui GitHub Releases:

- **[Download Coffee Shop Simulator APK (v1.0.0)](https://github.com/ayubtjan27/flutter-coffee_shop_simulator/releases/download/Coffee Shop Simulator.apk)**
- Lihat semua versi rilis di [GitHub Releases](https://github.com/ayubtjan27/flutter-coffee_shop_simulator/releases).

### Cara Install di Android
1. Unduh file `Coffee Shop Simulator.apk` ke perangkat Android.
2. Buka file APK yang sudah diunduh.
3. Jika muncul peringatan keamanan, aktifkan izin **Install unknown apps** / **Sumber tidak dikenal** untuk browser atau file manager yang digunakan.
4. Tekan **Install** dan tunggu hingga proses selesai.

## Menjalankan Proyek Secara Lokal

### Prasyarat
- Flutter SDK dan Android SDK terpasang
- Emulator Android atau perangkat fisik Android dengan USB debugging aktif

### Menjalankan Aplikasi & Build APK

Masuk ke direktori proyek atau gunakan skrip otomatis:

**Menggunakan Skrip PowerShell (`run-coffee-game.ps1`):**
```powershell
# Menjalankan emulator dan aplikasi Flutter (Debug)
.\run-coffee-game.ps1

# Menjalankan aplikasi sekaligus membuat file APK Release
.\run-coffee-game.ps1 -BuildApk

# Analisis, build APK, lalu commit dan push perubahan simulator yang relevan
.\run-coffee-game.ps1 -Analyze -BuildApk -CommitAndPush
```

## Alur Gameplay

1. Pelanggan menunggu di depan kasir. Tekan **Terima pesanan** untuk melihat
   catatannya pada balon; sebelum itu, balon belum muncul.
2. Pilih minuman dari menu kiri/kanan, lalu lengkapi Detail Kopi pada panel
   kanan. Sesudah pembayaran, pilih buat kopi atau simpan tiket sambil menerima
   pesanan berikutnya.
3. Adegan memakai sudut pandang di belakang barista. Geser area tengah atau
   gunakan tombol stasiun untuk berpindah manual antara espresso, sirup,
   steamer, mixing, dan finishing.
4. Pilih jenis sirup sebelum takaran pump dan jenis susu sebelum suhu. Ikuti
   catatan pesanan untuk shot, biji kopi, gula, es, dan penyajian.
5. Minuman siap ditampilkan pada meja pickup. Pelanggan berjalan mengambilnya
   otomatis; tombol **Panggil** mempercepat kedatangan. Kesalahan dan waktu
   layanan memengaruhi ulasan 1–3 bintang.
6. Satu menit waktu nyata sama dengan satu jam waktu permainan. Kelola stok,
   promo, skill, upgrade, dan etalase dari HUD.
7. Buka aplikasi **Peta** pada smartphone untuk melihat denah kedai atau
   berpindah ke jalan depan deretan ruko. Ruko tetangga dan quest ditandai
   segera hadir dan belum dapat dikunjungi.

Karakter dan adegan saat ini digambar serta dianimasikan secara prosedural
dengan Flame. Tampilan jalan/ruko juga masih berupa ilustrasi prosedural;
proyek Unreal Engine dan aset manusia 3D belum tersedia.

Build APK tersimpan di `releases\download\Coffee Shop Simulator.apk`. Opsi
`-CommitAndPush` bersifat opt-in; skrip hanya men-stage file Coffee Shop
Simulator yang telah ditentukan. Perubahan staged di luar scope tersebut
membuat proses berhenti sebelum commit agar pekerjaan lain tidak ikut ter-push.