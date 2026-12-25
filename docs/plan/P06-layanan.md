# P06 · Layanan anggota per fitur

**Tujuan** — Pecah IOS-06 menjadi PR kecil. Urutan awal di bawah dapat disesuaikan dengan prioritas produk dan kesiapan API.

| Subpaket | Ruang lingkup awal | Kasus penting |
| --- | --- | --- |
| P06A | Simpanan, iuran dan pinjaman | Presisi nominal, histori kosong dan akses terbatas |
| P06B | Poin dan transaksi | Ilustrasi home_points, pagination dan detail |
| P06C | Toko, Saldo Toko dan Kopi | Kesesuaian tiga gambar, ketersediaan dan status pesanan |
| P06D | Profil, kartu anggota dan notifikasi | Logo lengkap, privasi dan pergantian akun |

Untuk setiap subpaket, pilih satu layar terlebih dahulu. Telusuri Kotlin, route, controller dan izin Laravel. Catat kontrak, sumber gambar dan tes di PR. Mulai dari tampilan baca saja. Pisahkan tindakan keuangan ke PR dengan verifikasi server dan penanganan status transaksi yang belum pasti. Jangan mengulang transaksi otomatis.

**Bukti selesai per layar**

- [ ] Data sintetis dan QA diuji untuk sukses, kosong, gagal dan izin ditolak.
- [ ] Aset sesuai [P01](P01-aset.md), termasuk pemetaan tambahan bila ada. Navigasi dan aksesibilitas lulus.
- [ ] Reviewer dapat mengulang tes tanpa data pribadi. Fitur admin memiliki rencana dan pemeriksaan izin tersendiri.
