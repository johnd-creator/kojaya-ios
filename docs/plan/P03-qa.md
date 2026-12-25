# P03 · Login melalui QA

**Tujuan** — Hubungkan layanan dari P02 ke POST `/api/auth/login` di QA. Pertahankan mode simulasi sebagai default.

1. Periksa ulang MobileLoginRequest dan AuthController sesuai [peta API](../api.md). Konfigurasikan host QA HTTPS secara lokal. Tolak konfigurasi yang kosong atau di luar daftar QA.
2. Implementasikan adaptor URLSession dan penyimpanan token Keychain. Tampilkan penanda QA. Jangan mencatat isi permintaan, token atau kata sandi.
3. Uji pemetaan HTTP dengan respons sintetis sebelum mencoba akun uji QA. Tunda fitur ingat perangkat dan Google SSO.

**Bukti selesai**

- [ ] Tes mencakup sukses, 422, 429, timeout, respons rusak dan kegagalan Keychain. Kegagalan tidak membuka akses.
- [ ] Login QA berhasil dengan akun uji dan log bersih. Tanpa akses QA, catat bagian yang belum terbukti.
- [ ] Demo offline tetap lulus [QA](../qa.md).
