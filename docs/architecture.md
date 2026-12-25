# Arsitektur aplikasi

Keputusan awal menggunakan iPhone iOS 17+, SwiftUI, dan XcodeGen. Target minimum dan bundle ID sementara `com.example.kojaya.dev` perlu ditinjau sebelum distribusi. Proyek belum memiliki signing atau konfigurasi rilis.

| Lokasi | Tanggung jawab |
| --- | --- |
| `project.yml` | Sumber konfigurasi target aplikasi. Regenerasi dengan XcodeGen |
| `Kojaya/KojayaApp.swift` | Titik masuk dan tempat memasang dependensi |
| `Kojaya/Features/Auth` | Tampilan, fokus input, pesan kesalahan dan aksi anggota |
| `Sources/KojayaCore` | Tipe Swift, validasi dan pemetaan data yang bisa diuji tanpa UIKit |
| `Tests/KojayaCoreTests` | XCTest dengan input sintetis |
| `Package.swift` | Menjalankan tes core secara terpisah dari build aplikasi |

Target aplikasi mengompilasi sumber core secara langsung. Tes mengaksesnya lewat `@testable import KojayaCore`. Hindari menautkan paket yang sama sekali lagi di Xcode.

## Saat menambah jaringan

1. Pisahkan DTO (bentuk JSON) dari model layar. Buat protokol layanan login di core dan injeksikan implementasi simulasi di titik masuk.
2. Pindahkan state layar ke model `@MainActor` saat ada pekerjaan asinkron. Bedakan siap, memuat, gagal, dan berhasil. Nonaktifkan tombol saat memuat dan abaikan hasil permintaan yang dibatalkan.
3. Tempatkan URLSession, pemetaan HTTP dan konfigurasi host di adaptor jaringan. Batasi host HTTPS berdasarkan lingkungan. Simpan kredensial sesi di Keychain dan hapus saat keluar. Jangan simpan kata sandi.
4. Tentukan tujuan navigasi dari status anggota, langkah onboarding, dan izin yang diverifikasi. Jika status baru belum dipahami, tampilkan akses terbatas dan opsi mencoba lagi.

## Konsistensi visual

Gunakan hijau utama Android `#2E7D32` untuk aksi utama, warna sistem untuk permukaan dan teks, serta ikon bersama teks untuk kesalahan. Pastikan form dapat digulir saat keyboard terbuka. Periksa ukuran teks terbesar dan mode gelap sebelum review.
