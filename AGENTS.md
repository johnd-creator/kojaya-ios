# Aturan kerja Kojaya iOS

Berlaku di seluruh repo untuk Agy, reviewer, dan asisten coding. Baca [README](README.md) dan pilih satu tugas dari [roadmap](docs/roadmap.md).

## Sebelum menulis kode

1. Sebutkan perilaku yang ingin diubah, kondisi gagal, dan cara membuktikannya.
2. Cocokkan alur dengan Kotlin di `F:/kojayaapp` dan aturan server dengan Laravel di `F:/kojaya`. Di Mac gunakan checkout setara. Lihat [peta referensi](docs/api.md).
3. Bila keduanya berbeda, gunakan Laravel untuk kontrak dan izin. Catat selisih perilaku di PR. Jika referensi tidak tersedia, lanjutkan bagian offline dan tandai asumsi yang belum terverifikasi.
4. Batasi perubahan pada repo ini. Jangan menyalin kode, aset, respons asli, atau konfigurasi privat dari repo lain.

## Selama implementasi

- Gunakan SwiftUI, komponen sistem, teks Indonesia, Dynamic Type dan label VoiceOver. Pertahankan perilaku bisnis Android dengan navigasi native iOS.
- Ikuti [batas tanggung jawab](docs/architecture.md). Uji logika tanpa jaringan. Jelaskan kebutuhan dependensi baru dalam PR.
- Jangan mengarang endpoint, enum, hak akses, status keanggotaan, atau rumus saldo. Tampilkan data keuangan sesuai presisi dan satuan server. Hindari Double untuk nominal.
- Repo ini publik. Jangan commit token, profil signing, berkas lingkungan, identitas anggota, maupun tangkapan layar berisi data asli. Jangan mencatat password atau header otorisasi.
- Gunakan simulasi secara default. Integrasi berikutnya memakai QA yang disetujui tim. Jangan jalankan tes terhadap produksi.
- Pisahkan fitur anggota dan admin. Tindakan sensitif memerlukan otorisasi server. Jangan mengulang transaksi otomatis setelah timeout.

## Sebelum menyerahkan

Jalankan [pemeriksaan](docs/qa.md), perbarui dokumen terdampak dan gunakan [template PR](.github/pull_request_template.md). Laporkan pengujian yang belum dijalankan dengan alasannya. Jangan mengklaim integrasi selesai hanya karena demo berhasil.
