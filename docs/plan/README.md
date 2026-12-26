# Paket pengembangan Kojaya iOS

Ambil **satu paket** per sesi. Setiap paket dapat dipecah menjadi beberapa PR kecil. Tanda centang berarti semua kriteria paket sudah dibuktikan. Kotak kosong dapat berarti implementasi sudah ada tetapi bukti pengujian belum lengkap.

| Selesai | Paket | Prasyarat | Hasil |
| --- | --- | --- | --- |
| [ ] | [P01 · Identitas dan aset](P01-aset.md) | Checkout Android untuk verifikasi | Logo asli pada demo dan pemeriksaan aset |
| [ ] | [P02 · Login simulasi](P02-login.md) | Demo awal. Logika dapat dimulai saat aset belum tersedia | IOS-01 dan IOS-02 |
| [ ] | [P03 · Login QA](P03-qa.md) | P02 dan akses QA | IOS-03 |
| [ ] | [P04 · Sesi anggota](P04-sesi.md) | P03 | IOS-04 |
| [ ] | [P05 · Beranda](P05-beranda.md) | P01 dan P04 | IOS-05 dengan sembilan ilustrasi asli |
| [ ] | [P06 · Layanan anggota](P06-layanan.md) | P05 | IOS-06 dipecah per layanan |

## Audit implementasi dan pekerjaan tersisa

| Paket | Sudah ada | Bukti atau pekerjaan berikutnya |
| --- | --- | --- |
| P01 | Verifikasi 11 hash, identifikasi launcher dan katalog Xcode | Periksa hasil build bermerek dengan sumber privat, gambar terang dan gelap, serta VoiceOver di Mac |
| P02 | DTO, simulasi sukses dan gagal, pencegahan submit ganda, tes pembatalan dan login ulang | [Uji alur UI offline](../qa.md) dari keyboard sampai logout |
| P03 | Konfigurasi QA, URLSession, pemetaan error dan Keychain | Validasi konfigurasi di build QA lokal, login akun uji dan cek log perangkat |
| P04 | Restore, pemeriksaan lifecycle, logout dan isolasi respons akun lama | Uji Keychain iPhone fisik, buka ulang, pencabutan server dan ganti akun QA |
| P05 | Beranda, pemetaan menu, pembatasan status dan validasi ringkasan | Bandingkan sembilan ilustrasi, aksesibilitas dan navigasi iPhone kecil dengan Android |
| P06 | Layar baca saja, adaptor HTTP dan navigasi halaman di tujuh riwayat | Uji data anggota QA per layar dan perubahan jumlah halaman saat data berubah |

CI mencakup unit test, simulator, Keychain, alur UI offline dan kompilasi katalog sintetis. Bukti visual dengan aset privat dan sesi akun QA memerlukan pengujian terpisah.

## Cara menjalankan

Contoh instruksi untuk Agy

> Kerjakan P01 saja. Baca GEMINI.md, periksa sumber Android dan tulis rencana sebelum mengedit. Jalankan tes yang relevan. Laporkan bukti, kendala dan sisa pekerjaan, lalu berhenti di batas paket.

Gunakan [roadmap teknis](../roadmap.md) untuk detail IOS-01 hingga IOS-06. Ikuti [QA](../qa.md) dan [template PR](../../.github/pull_request_template.md). Jika tes gagal atau lingkungan belum tersedia, biarkan kotak kosong dan catat langkah untuk melanjutkan. Jangan membuka akses produksi untuk melewati kendala QA.
