# P04 · Pemulihan sesi dan logout

**Tujuan** — Tentukan layar awal dari sesi dan izin aktual anggota setelah aplikasi dibuka kembali.

1. Telusuri SessionManager.kt, AuthController dan TokenAbilityResolver. Verifikasi GET `/api/auth/session` dan POST `/api/auth/logout`.
2. Pisahkan keadaan tanpa sesi, memeriksa, aktif, akses terbatas, kedaluwarsa dan gangguan koneksi. Jangan tampilkan data privat sebelum pemeriksaan selesai.
3. Saat keluar, bersihkan Keychain, cache akun dan navigasi. Jika server tidak terjangkau, jelaskan bahwa pencabutan jarak jauh belum terkonfirmasi. Abaikan respons dari akun lama.

**Bukti selesai**

- [ ] Tes buka ulang dengan sesi valid, 401, 403, offline dan status anggota tidak dikenal.
- [ ] Setelah logout atau berganti akun, layar sebelumnya dan data akun lama tidak bisa diakses.
- [ ] Uji navigasi dengan akun QA. Jangan aktifkan perpanjangan otomatis sebelum kontraknya diuji.
