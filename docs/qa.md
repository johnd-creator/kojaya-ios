# Pemeriksaan sebelum merge

Jalankan `bash scripts/check.sh` di Mac. Skrip menjalankan XCTest lewat Swift Package Manager, membuat proyek Xcode, lalu membangun aplikasi Debug untuk simulator tanpa signing. [GitHub Actions](../.github/workflows/ios.yml) menjalankan perintah yang sama. Build ini tidak membuka layar secara otomatis.

## Cek manual demo

Buka aplikasi pada simulator iPhone kecil dan ukuran standar. Gunakan data fiktif.

| Tindakan | Hasil yang diharapkan |
| --- | --- |
| Tekan Coba masuk dengan kedua kolom kosong | Pesan email tampil dan fokus kembali ke email |
| Masukkan `a@@example.org` | Input ditolak |
| Isi `demo@example.org`, kosongkan kata sandi | Pesan kata sandi dan fokus pada kolom terkait |
| Masukkan kata sandi fiktif, tekan Go | Dialog menyatakan belum ada sesi, kata sandi dibersihkan |
| Matikan koneksi dan ulangi | Hasil identik, tidak ada ketergantungan jaringan |
| Coba mode gelap dan teks aksesibilitas terbesar | Label utuh, pesan terbaca dan tombol bisa dijangkau |
| Navigasi dengan VoiceOver | Urutan email, kata sandi dan aksi jelas. Kesalahan dapat ditemukan tanpa mengandalkan warna |

## Laporan bug

Cantumkan versi iOS, perangkat, commit, urutan tindakan, hasil aktual dan ekspektasi. Gunakan reproduksi sintetis. Periksa layar, log serta metadata sebelum mengunggah bukti publik.
