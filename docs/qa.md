# Pemeriksaan sebelum merge

Jalankan `bash scripts/check.sh` di Mac. Skrip menjalankan XCTest lewat Swift Package Manager, membuat proyek Xcode, lalu membangun aplikasi Debug untuk simulator tanpa signing. [GitHub Actions](../.github/workflows/ios.yml) menjalankan perintah yang sama. Build ini tidak membuka layar secara otomatis.

## Cek manual demo

Buka aplikasi pada simulator iPhone kecil dan ukuran standar. Gunakan data fiktif.

| Tindakan | Hasil yang diharapkan |
| --- | --- |
| Tekan Coba masuk dengan kedua kolom kosong | Pesan email tampil dan fokus kembali ke email |
| Masukkan `a@@example.org` | Input ditolak |
| Isi `demo@example.org`, kosongkan kata sandi | Pesan kata sandi dan fokus pada kolom terkait |
| Pilih Berhasil, masukkan kata sandi fiktif, tekan Go | Beranda simulasi terbuka, fitur Simpanan dapat dimuat |
| Keluar dari beranda dan masuk ulang | Formulir kosong, layar akun sebelumnya tidak muncul |
| Pilih Kredensial ditolak atau Timeout | Pesan kegagalan muncul, pengguna bisa mencoba lagi |
| Matikan koneksi dan ulangi | Hasil identik, tidak ada ketergantungan jaringan |
| Coba mode gelap dan teks aksesibilitas terbesar | Label utuh, pesan terbaca dan tombol bisa dijangkau |
| Navigasi dengan VoiceOver | Urutan email, kata sandi dan aksi jelas. Kesalahan dapat ditemukan tanpa mengandalkan warna |

## Regresi sesi dan beranda

Jalankan `swift test --filter MemberSessionTests` di Mac. Tes menahan respons logout sampai akun baru aktif, memeriksa kegagalan baca dan hapus token, serta membedakan nol dengan nominal yang hilang. Saat status anggota terbaru tidak tersedia, beranda harus menyembunyikan ringkasan.

Untuk cek manual dengan data uji, pastikan tombol **Keluar** tetap tersedia saat beranda sedang memuat, kosong, gagal, atau dibatasi. Putuskan koneksi saat logout QA dan periksa pemberitahuan pencabutan server. Jika penghapusan Keychain gagal, verifikasi pesan peringatan dan periksa kembali penyimpanan sebelum membuka ulang aplikasi.

## Laporan bug

Cantumkan versi iOS, perangkat, commit, urutan tindakan, hasil aktual dan ekspektasi. Gunakan reproduksi sintetis. Periksa layar, log serta metadata sebelum mengunggah bukti publik.
