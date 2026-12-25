# P05 · Beranda anggota

**Tujuan** — Hadirkan beranda native dengan identitas Android, data anggota yang benar dan menu sesuai izin.

1. Periksa DashboardScreen.kt, rute Laravel, status onboarding dan kemampuan token. Petakan kondisi yang mengizinkan tiap menu. Gunakan data sintetis dahulu.
2. Pakai komponen logo dan sembilan ilustrasi [P01](P01-aset.md). Bedakan ilustrasi saldo utama dan Saldo Toko. Pertahankan rasio gambar. Beri label aksesibel pada tombol dan sembunyikan gambar dekoratif dari VoiceOver.
3. Tangani memuat, kosong, gagal, coba lagi dan akses dibatasi. Jaga presisi nominal. Tampilkan aksi hanya bila tujuan navigasi tersedia dan izin sesuai.

**Bukti selesai**

- [ ] Periksa seluruh gambar dalam preview dengan fixture lengkap. Bandingkan per fungsi terhadap Android dalam mode terang dan gelap.
- [ ] Tes izin kosong, onboarding belum lengkap dan kegagalan memuat. Tidak ada saldo palsu atau tombol buntu.
- [ ] Pada iPhone kecil dengan teks terbesar, label tetap terbaca. Ilustrasi dekoratif boleh disembunyikan jika ruang sempit.
