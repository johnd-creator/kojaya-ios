# Petunjuk untuk Agy

Ikuti [AGENTS.md](AGENTS.md) dan [panduan hari pertama](docs/onboarding.md). Buka [indeks paket](docs/plan/README.md) pada awal setiap sesi. Mulai dari **P01 · Identitas visual dan sumber gambar**. Kerjakan satu paket yang diminta atau paket pertama yang belum selesai dengan prasyarat terpenuhi.

## Sebelum mengedit

Tulis rencana singkat berisi ID paket, perilaku yang diubah, file yang akan disentuh, kondisi gagal dan cara mengujinya. Telusuri Kotlin di `F:/kojayaapp` untuk perilaku layar dan Laravel di `F:/kojaya` untuk kontrak serta izin. Gunakan [roadmap](docs/roadmap.md) untuk rincian teknis.

## Logo dan gambar wajib sama dengan KojayaApp

- Baca [pemetaan P01](docs/plan/P01-aset.md) dan cocokkan sumber dengan [SHA-256](docs/plan/android-assets.sha256). Gunakan gambar yang dipanggil layar Android terkait. Aturan ini berlaku juga untuk layar baru.
- Gunakan `logo_kojaya_full.png` untuk login, splash, beranda dan kartu anggota. Ganti simbol daun sementara di login pada P01. Jangan jadikan huruf K sebagai pengganti logo lengkap.
- Gunakan kesembilan gambar `home_*.webp` sesuai fungsi di DashboardScreen.kt. Pertahankan proporsi, warna dan transparansi. Jangan menggambar ulang atau mengganti artwork dengan emoji, SF Symbols, stok atau gambar generatif. Ikon sistem tetap boleh untuk kontrol native seperti tombol kembali.
- Gunakan sumber lokal terverifikasi sesuai P01. Jangan menyalin aset ke repo publik. Jika sumber hilang atau hash berbeda, laporkan nama file dan lanjutkan bagian independen. Demo teks saja tidak memenuhi kriteria visual.

## Saat menyerahkan

Jalankan [QA](docs/qa.md). Laporkan ID paket, file berubah, hasil tes, kecocokan aset, bukti visual yang aman dan pekerjaan tersisa. Centang paket hanya setelah seluruh bukti terpenuhi. Hentikan pekerjaan di batas paket kecuali pengguna meminta kelanjutan.
