# Coffee Shop Simulator

Game simulasi coffee shop Android berbasis Flutter dan Flame.

## Download APK Android

**[Unduh Coffee Shop Simulator APK terbaru](https://github.com/ayubtjan27/flutter-coffee_shop_simulator/releases/latest/download/CoffeeShopSimulator.apk)**

APK hasil build lokal disimpan di:

```text
mobile_apps\coffee_shop_simulator\releases\download\CoffeeShopSimulator.apk
```

GitHub Release diterbitkan otomatis setelah perubahan pada branch `main`
berhasil di-push dan workflow **Android Release** lulus. File APK di folder
lokal tidak ditambahkan ke Git agar file biner besar tidak memenuhi riwayat
repository.

### Instalasi dan update

1. Unduh APK dari tautan di atas, lalu buka file tersebut di Android.
2. Jika diminta, izinkan **Install unknown apps** untuk Coffee Shop Simulator
   pada Pengaturan Android.
3. Setujui pemasangan di layar installer Android.
4. Pada versi aplikasi yang memiliki pemeriksaan update, aplikasi mengecek
   GitHub Releases saat dibuka. Jika update tersedia, tekan **Unduh & pasang**,
   izinkan pemasangan dari sumber ini bila diminta, kembali ke aplikasi, lalu
   tekan **Pasang lagi** dan setujui installer.

Android tidak mengizinkan aplikasi biasa memasang APK secara diam-diam.
Pengguna tetap perlu memberi izin sumber instalasi dan mengonfirmasi layar
installer. Pemeriksaan otomatis bekerja untuk GitHub Releases publik dan
memerlukan koneksi internet. Update otomatis hanya tersedia setelah versi
dengan fitur pemeriksaan update ini dipasang setidaknya satu kali. APK lama
yang dibuat dengan debug key perlu di-uninstall satu kali sebelum memasang APK
pertama yang ditandatangani dengan release key baru. Progress permainan yang
tersinkron ke server tetap mengikuti akun/profilnya.

## Signing key dan update Android

APK Android hanya dapat memperbarui aplikasi terpasang bila setiap rilis
memakai sertifikat yang sama. Jangan membuat key baru untuk setiap build dan
jangan mengunggah keystore atau password ke Git.

1. Pastikan JDK dari Android Studio tersedia, lalu buat key satu kali:

   ```powershell
   keytool -genkeypair -v `
     -keystore "$HOME\coffee-shop-release.jks" `
     -alias coffee-shop `
     -keyalg RSA -keysize 2048 -validity 10000
   ```

   Simpan dan backup file keystore serta password di tempat privat yang aman.
2. Simpan file sebagai `coffee-shop-release.jks` di root repository atau
   `mobile_apps\coffee_shop_simulator\android\app\coffee-shop-release.jks`.
   Runner menyalinnya ke lokasi Android yang diperlukan bila file hanya ada di
   root. Keystore dan `android\key.properties` diabaikan Git.
3. Buat `mobile_apps\coffee_shop_simulator\android\key.properties` secara lokal
   dengan format berikut. Isi password lokal secara privat; jangan masukkan
   password ke perintah yang tersimpan di shell history.

   ```properties
   storeFile=app/coffee-shop-release.jks
   keyAlias=coffee-shop
   keyPassword=ISI_PASSWORD_KEY
   storePassword=ISI_PASSWORD_KEYSTORE
   ```

4. Di GitHub, buka **Settings → Secrets and variables → Actions** dan buat
   repository secrets berikut dengan nilai dari key yang sama:
   `RELEASE_KEYSTORE_BASE64` (isi keystore yang di-Base64),
   `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`, dan `RELEASE_STORE_PASSWORD`.
   Jangan mengirim nilai ini di chat atau menyimpan file hasil Base64 di repo.
5. Setelah push, workflow **Android Release** menjalankan analisis, tes,
   menandatangani APK, lalu menerbitkannya. Bila secrets belum tersedia, workflow
   berhenti dan tidak menerbitkan APK yang tidak bisa memperbarui instalasi.

Untuk menyalin teks Base64 ke clipboard Windows tanpa menulisnya ke file:

```powershell
[Convert]::ToBase64String(
  [IO.File]::ReadAllBytes("$HOME\coffee-shop-release.jks")
) | Set-Clipboard
```

Paste langsung ke secret `RELEASE_KEYSTORE_BASE64` di GitHub Settings, lalu
bersihkan clipboard setelah selesai.

## Build, jalankan, dan publish dari Windows

Jalankan PowerShell dari root repository (`C:\Data\Project\Game`):

```powershell
.\run-coffee-game.ps1
```

Skrip akan:

1. Menggunakan perangkat Android yang terhubung, atau menyalakan emulator
   `Medium_Phone_API_37.0`.
2. Menjalankan `flutter pub get`.
3. Memulai `flutter run` di perangkat.
4. Men-stage hanya `run-coffee-game.ps1`, workflow release, dan proyek Flutter;
   perubahan `backend`, `docker`, atau direktori lain tidak ikut di-commit.
5. Membuat commit bertanggal dengan salah satu dari 10 variasi pesan.
6. Menjalankan `flutter build apk --release` dan menyalin APK ke
   `releases\download\CoffeeShopSimulator.apk`.
7. Mendorong commit ke `origin/main`. GitHub Actions lalu menjalankan analisis,
   tes, build, dan menerbitkan `CoffeeShopSimulator.apk` sebagai GitHub Release.

Opsi yang tersedia:

```powershell
.\run-coffee-game.ps1 -Analyze       # Jalankan flutter analyze dan flutter test
.\run-coffee-game.ps1 -SkipPush      # Build dan salin APK tanpa commit/push
.\run-coffee-game.ps1 -SkipBuildApk  # Push source; GitHub Actions tetap build APK
.\run-coffee-game.ps1 -ForceRestart # Mulai ulang sesi flutter run yang aktif
.\run-coffee-game.ps1 -SkipBrowser  # Lewati pemeriksaan browser
```

Untuk memakai perangkat fisik, aktifkan USB debugging, sambungkan perangkat,
dan pastikan `adb devices` menampilkan status `device`. Skrip hanya melakukan
auto-push dari branch `main`; file staged di luar proyek game membuat proses
berhenti demi mencegah perubahan tak terkait ikut ter-push.

Jika ditemukan `.git\index.lock` berumur lebih dari 10 menit tanpa proses Git
aktif untuk repository ini, skrip memindahkannya ke file cadangan
`index.lock.stale.<timestamp>` (tidak menghapusnya). Lock yang masih baru atau
terkait proses Git aktif tidak disentuh; tunggu proses selesai lalu jalankan
ulang skrip.

## Gameplay saat ini

- Terima pesanan, pilih minuman dan detail racikan, cetak invoice, dan proses
  pembayaran.
- Buat kopi melalui langkah resep, lalu sajikan di meja pickup.
- Kelola saldo, stok, promo, skill, upgrade, dan pelanggan.
- Aplikasi Peta menampilkan interior coffee shop dan ilustrasi lingkungan ruko
  depan/belakang dengan jalan setapak. Ruko tetangga dan quest masih **segera
  hadir**.
- Saat membuat kopi dan berada di luar kedai, gunakan joystick kiri bawah untuk
  menggerakkan avatar. Geser area scene untuk mengubah sudut kamera.
- Side Job memiliki prototipe memancing berbasis getaran umpan, timing hook,
  tegangan tali, arah tarikan, dan ikan dengan beberapa rarity. Menebang pohon
  memberi buah yang bisa dimakan untuk energi atau dijual.

Karakter dan lingkungan saat ini merupakan gambar prosedural 2D Flutter/Flame,
bukan manusia fotorealistis atau Unreal Engine. Fishing dan panen buah masih
prototipe gameplay; inventory side job belum disimpan permanen. Penyesuaian
menyeluruh dan verifikasi visual langsung pada perangkat Realme 9 Pro+ tetap
memerlukan pengujian di perangkat fisik.
