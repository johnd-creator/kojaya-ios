# Rencana kerja Agy

Ikuti [urutan paket P01–P06](plan/README.md). Mulai dengan [P01 · Identitas dan aset](plan/P01-aset.md). Rincian teknis di bawah dimulai pada P02. Kode awal menyediakan formulir offline, payload minimal, dan pemeriksaan otomatis.

## IOS-01 · Decode respons login anggota

Tugas pertama P02 dapat dikerjakan tanpa akses server.

1. Buat `Tests/KojayaCoreTests/LoginResponseTests.swift` dan `Sources/KojayaCore/LoginResponse.swift`. Gunakan [kontrak](api.md).
2. Uji potongan JSON sintetis ini untuk DTO minimal. Tambahkan kolom hanya sesuai kebutuhan layar.

```json
{"token_type":"Bearer","token":"fixture-only","abilities":[],"user":{"id":1,"name":"Anggota Demo","email":"demo@example.org"},"member_status":null}
```

3. Uji kunci session absen, status null, kolom tambahan yang tidak dikenal dan token hilang. Tolak token kosong sebelum membuat sesi. Pastikan objek token dari GET session gagal jika dipakai sebagai respons login.
4. Jalankan `swift test --filter LoginResponseTests` lalu `bash scripts/check.sh`. Lampirkan hasil di PR. Jangan menghubungkan jaringan dalam tugas ini.

## Urutan berikutnya

| Tugas | Ketergantungan | Selesai ketika |
| --- | --- | --- |
| IOS-02 · Layanan simulasi | IOS-01 | Layar memuat, gagal, mencoba lagi dan sukses dengan data fiktif. Ketukan ganda menghasilkan satu permintaan |
| IOS-03 · Login QA | IOS-02 dan host QA terverifikasi | URLSession menangani sukses, 422, 429 dan timeout. Token disimpan aman dan demo tetap tersedia |
| IOS-04 · Sesi dan logout | IOS-03 | Buka ulang, 401, logout, dan pergantian akun diuji tanpa data tertinggal |
| IOS-05 · Beranda anggota | IOS-04 | Status onboarding, akun dibatasi, dan izin kosong mengarah ke layar yang sesuai hasil pemeriksaan backend |
| IOS-06 · Fitur berikutnya | IOS-05 | Petakan prioritas bersama tim untuk simpanan, pinjaman, toko, notifikasi dan admin. Dokumentasikan kontrak per fitur sebelum implementasi |

Google SSO, ingat perangkat, transaksi dan distribusi TestFlight memerlukan pekerjaan terpisah. Jangan menampilkan tombol yang belum memiliki alur lengkap.
