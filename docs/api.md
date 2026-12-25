# Kontrak autentikasi anggota

Catatan implementasi berdasarkan checkout Android `42d9856` dan Laravel `a6478490`. Periksa ulang saat implementasi. Belum ada panggilan HTTP di demo.

## Peta referensi lokal

- Android di `F:/kojayaapp/app/src/main/java/com/kojaya/kojaya`. Baca `ui/auth/LoginScreen.kt`, `data/auth/AuthApi.kt`, `core/session/SessionManager.kt` dan `core/network/SessionRenewalInterceptor.kt`.
- Laravel di `F:/kojaya`. Telusuri `routes/api.php` → `app/Http/Requests/Api/MobileLoginRequest.php` → `app/Http/Controllers/Api/AuthController.php`. Untuk izin baca `app/Services/Auth/TokenAbilityResolver.php`. Untuk perpanjangan sesi baca `app/Http/Controllers/Api/MemberSessionController.php`.

## Urutan integrasi

| Metode dan path | Pemakaian |
| --- | --- |
| POST `/api/auth/login` | Email dan kata sandi. Respons memuat token Bearer |
| GET `/api/auth/session` | Periksa sesi terautentikasi dan middleware `ability.dual:profile:read` |
| POST `/api/auth/logout` | Keluar dari sesi aktif |
| GET `/api/auth/session-capabilities` | Periksa dukungan sebelum mengaktifkan sesi yang dapat diperpanjang |
| POST `/api/auth/session/renew` | Perpanjangan sesi setelah kontrak perangkat diuji |

Kirim JSON dengan `Accept: application/json`. Untuk rute terautentikasi gunakan header `Authorization: Bearer <token>`. Simpan alamat QA di konfigurasi lokal saat integrasi dimulai.

Contoh payload minimal untuk alur anggota

```json
{"email":"demo@example.org","password":"contoh-fiktif","app":"member"}
```

Laravel mewajibkan email valid dan password string. Klien menetapkan app ke member. Validasi lokal hanya menyaring kesalahan dasar. Kolom opsional meliputi `device_name` (maks. 255), `device_id` (maks. 100), `session_protocol` (2) dan `remember_device` (boolean). Jangan aktifkan ingat perangkat sebelum alur renew dan pencabutan diuji.

## Dua bentuk token

- Login mengembalikan `token` string, `token_type`, `abilities`, `user` dan `auth_result`. Perhatikan `member_status`, `validation_status`, `lifecycle_experience` dan `onboarding_next_step` yang dapat bernilai null. Kunci `session` dapat absen.
- Pemeriksaan sesi mengembalikan `user` dan objek `token` dengan `abilities` di dalamnya. Jangan menimpa token Bearer menggunakan objek ini.

## Respons gagal yang perlu diuji

Untuk 422 saat login, tampilkan pesan aman tanpa membocorkan keberadaan akun. Untuk 401 pada sesi, hentikan akses data privat dan arahkan ke pemulihan sesi. Untuk 403, pertahankan batas izin. Untuk 429, cegah pengiriman berulang. Uji juga timeout, JSON tidak lengkap dan akun terblokir. Verifikasi status serta pesan sebenarnya terhadap backend QA sebelum menyatakan integrasi siap.
