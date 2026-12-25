# P02 · Login anggota dengan simulasi

**Tujuan** — Uji pengalaman masuk tanpa jaringan. Mulai dari [IOS-01](../roadmap.md) lalu lanjutkan IOS-02 dalam PR terpisah.

1. Buat LoginResponse dan tes JSON sintetis sesuai [kontrak](../api.md). Pisahkan token string login dari objek token sesi.
2. Injeksi layanan simulasi ke model layar. Sediakan kondisi memuat, berhasil, kredensial ditolak dan timeout. Tampilkan pesan Indonesia dan aksi coba lagi.
3. Cegah pengiriman ganda lewat tombol dan keyboard. Batalkan permintaan saat layar ditutup. Gunakan logo P01 saat tersedia.

**Bukti selesai**

- [ ] Token hilang, kosong atau berbentuk objek ditolak. Status null dan session absen diterima sesuai kontrak.
- [ ] Dua ketukan hanya memanggil layanan sekali. Respons terlambat tidak mengubah layar yang sudah ditutup.
- [ ] Tes berjalan offline dan demo tidak membuat sesi sungguhan.
