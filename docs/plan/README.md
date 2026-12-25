# Paket pengembangan Kojaya iOS

Ambil **satu paket** per sesi. Setiap paket dapat dipecah menjadi beberapa PR kecil. Tanda centang berarti semua kriteria paket sudah dibuktikan. Pekerjaan awal yang tersedia hanya demo login offline, tes payload, dan build CI.

| Selesai | Paket | Prasyarat | Hasil |
| --- | --- | --- | --- |
| [ ] | [P01 · Identitas dan aset](P01-aset.md) | Checkout Android untuk verifikasi | Logo asli pada demo dan pemeriksaan aset |
| [ ] | [P02 · Login simulasi](P02-login.md) | Demo awal. Logika dapat dimulai saat aset belum tersedia | IOS-01 dan IOS-02 |
| [ ] | [P03 · Login QA](P03-qa.md) | P02 dan akses QA | IOS-03 |
| [ ] | [P04 · Sesi anggota](P04-sesi.md) | P03 | IOS-04 |
| [ ] | [P05 · Beranda](P05-beranda.md) | P01 dan P04 | IOS-05 dengan sembilan ilustrasi asli |
| [ ] | [P06 · Layanan anggota](P06-layanan.md) | P05 | IOS-06 dipecah per layanan |

## Cara menjalankan

Contoh instruksi untuk Agy

> Kerjakan P01 saja. Baca GEMINI.md, periksa sumber Android dan tulis rencana sebelum mengedit. Jalankan tes yang relevan. Laporkan bukti, kendala dan sisa pekerjaan, lalu berhenti di batas paket.

Gunakan [roadmap teknis](../roadmap.md) untuk detail IOS-01 hingga IOS-06. Ikuti [QA](../qa.md) dan [template PR](../../.github/pull_request_template.md). Jika tes gagal atau lingkungan belum tersedia, biarkan kotak kosong dan catat langkah untuk melanjutkan. Jangan membuka akses produksi untuk melewati kendala QA.
