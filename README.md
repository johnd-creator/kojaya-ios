# Kojaya iOS

[![iOS](https://github.com/johnd-creator/kojaya-ios/actions/workflows/ios.yml/badge.svg)](https://github.com/johnd-creator/kojaya-ios/actions/workflows/ios.yml)

Aplikasi native SwiftUI untuk layanan anggota koperasi Kojaya. Iterasi pertama berisi **demo login offline** untuk iPhone dengan iOS 17+. Gunakan data fiktif. Aplikasi belum menghubungi server, menyimpan sesi, atau mengakses saldo.

## Jalankan di Mac

Pasang Xcode 16 atau lebih baru, runtime iOS Simulator, dan Homebrew. Buka Xcode sekali untuk menyelesaikan instalasi.

```sh
git clone https://github.com/johnd-creator/kojaya-ios.git
cd kojaya-ios
brew install xcodegen
bash scripts/check.sh
open Kojaya.xcodeproj
```

Pilih skema **Kojaya**, pilih simulator iPhone lalu tekan **⌘R**. Coba `demo@example.org` dan kata sandi fiktif. Dialog menjelaskan bahwa sesi belum dibuat.

## Jalur belajar Agy

| Urutan | Panduan | Hasil |
| --- | --- | --- |
| 1 | [Aturan kerja](AGENTS.md) dan [kontribusi](CONTRIBUTING.md) | Tahu batas perubahan dan cara membuka PR |
| 2 | [Hari pertama](docs/onboarding.md) | Bisa menjalankan demo dan menemukan kode terkait |
| 3 | [Arsitektur](docs/architecture.md) | Tahu tempat menaruh perubahan |
| 4 | [Kontrak API](docs/api.md) | Bisa membedakan respons login dan sesi |
| 5 | [Paket kerja P01–P06](docs/plan/README.md) dan [roadmap](docs/roadmap.md) | Mulai P01 dengan verifikasi logo dan gambar Android |
| 6 | [Pengujian](docs/qa.md) | Punya bukti untuk review |

Repo Android dan Laravel diperlukan saat memeriksa perubahan perilaku atau kontrak. Demo dan pengujian awal berdiri sendiri.
