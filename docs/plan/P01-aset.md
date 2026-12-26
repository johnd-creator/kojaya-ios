# P01 · Identitas visual dan sumber gambar

**Tujuan** — Ganti simbol daun sementara di layar login dengan logo lengkap Kojaya. Siapkan cara memakai ilustrasi yang sama di layar berikutnya. Paket ini tidak mengubah autentikasi.

## Sumber yang diperiksa

Checkout `F:/kojayaapp` pada `42d9856`. Di Mac gunakan checkout setara. Semua nama di bawah ini relatif terhadap `app/src/main/res/drawable-nodpi/`, kecuali ikon aplikasi.

| Layar atau fungsi | Berkas Android |
| --- | --- |
| Splash, login, header beranda, kartu anggota | `logo_kojaya_full.png` |
| Ilustrasi saldo | `home_wallet.webp` |
| Bayar Iuran | `home_dues.webp` |
| Simpanan | `home_savings.webp` |
| Pinjaman | `home_loan.webp` |
| Poin dan hero saldo poin | `home_points.webp` |
| Kopi | `home_coffee.webp` |
| Transaksi | `home_transactions.webp` |
| Toko | `home_store.webp` |
| Saldo Toko | `home_store_credit.webp` |
| Ikon aplikasi sesuai bentuk K biru-hijau pada launcher adaptif | `branding/source/logo_k.png` dari root Android |

Periksa `ui/components/KojayaGlass.kt` untuk KojayaBrandLogo dan `ui/member/home/DashboardScreen.kt` untuk pemetaan menu di bawah `app/src/main/java/com/kojaya/kojaya/`. Periksa juga pemanggil di LoginScreen, SplashScreen, MemberCardScreen dan LoyaltyScreen. Berkas lama bernama serupa tidak boleh menggantikan gambar aktif.

## Build lokal bermerek

Launcher aktif Android mengacu ke `mipmap/ic_launcher_foreground` melalui XML adaptif. Bentuknya cocok dengan `branding/source/logo_k.png`. Gambar Play Store lama memiliki desain berbeda. Gunakan sumber K biru-hijau dengan latar putih untuk ikon iOS.

```sh
export KOJAYA_ANDROID_ASSETS_DIR="$PWD/../kojayaapp"
bash scripts/check.sh
bash scripts/ui-test.sh
```

Skrip memeriksa hash, mengonversi ilustrasi WebP ke PNG di `build/Brand` dan membuat AppIcon 1024 x 1024 sebelum XcodeGen memuat `project-branded.yml`. Tes perangkat memeriksa logo dan sembilan ilustrasi melalui UIImage. Simpan screenshot bermerek di lingkungan privat. Untuk kembali ke demo, jalankan `unset KOJAYA_ANDROID_ASSETS_DIR` dan `bash scripts/check.sh`.

## Langkah

1. Dari root iOS di Mac, verifikasi [daftar SHA-256](android-assets.sha256) dengan perintah berikut. Ganti lokasi checkout sesuai mesin.

```sh
manifest="$PWD/docs/plan/android-assets.sha256"
(cd ../kojayaapp && shasum -a 256 -c "$manifest")
```

2. Jika ada selisih, periksa revisi Android dan pemanggilnya. Dokumentasikan perubahan sebelum memperbarui daftar. Jangan mengganti hash hanya agar pemeriksaan lolos.
3. Rancang target build lokal yang membaca sumber eksternal terverifikasi melalui konfigurasi lokal dan menghasilkan resource di direktori build sementara. Pertahankan repo publik bebas salinan aset dan path mesin. Pastikan demo CI tanpa checkout Android tetap dapat dibangun dengan teks Kojaya saja. Build bermerek harus gagal dengan nama berkas yang hilang atau berbeda.
4. Buat komponen SwiftUI bersama untuk logo. Gunakan warna asli, rasio proporsional, dan label VoiceOver Kojaya satu kali. Ganti `leaf.fill` di MemberLoginView. Jangan menggambar ulang, mewarnai ulang, memotong logo, atau memakai simbol sistem sebagai penggantinya.
5. Jika format perlu dikonversi untuk build, periksa dimensi, piksel hasil decode, profil warna dan transparansi terhadap sumber. Hash sumber tetap menjadi acuan. Untuk gambar baru di luar tabel, telusuri pemanggil Kotlin dan tambahkan pemetaan sebelum implementasi. Jangan sertakan QR pembayaran, foto anggota, atau data server dalam paket gambar.

## Bukti selesai

- [x] Semua 11 sumber cocok. Identitas launcher sudah diperiksa terpisah sebelum dipakai.
- [ ] Login bermerek menampilkan logo yang sama dengan Android dalam mode terang dan gelap, termasuk saat teks diperbesar.
- [x] Uji sumber hilang dan hash salah memakai fixture lokal. Checkout Android tetap utuh.
- [ ] Build demo bersih dan build bermerek lulus. Diff publik bebas aset privat. Simpan bukti visual terbatas secara privat bila perlu.
