# Kojaya iOS

[![iOS](https://github.com/johnd-creator/kojaya-ios/actions/workflows/ios.yml/badge.svg)](https://github.com/johnd-creator/kojaya-ios/actions/workflows/ios.yml)

Aplikasi SwiftUI untuk iPhone dengan iOS 17+. Mode bawaan menjalankan simulasi offline dari login sampai beranda dan layanan anggota dengan sesi dalam memori. Gunakan data fiktif. Mode QA terpisah memakai URLSession dan Keychain. Lihat [status paket dan batas pengujian](docs/plan/README.md).

## Jalankan di Mac

Pasang Xcode 16 atau lebih baru, runtime iOS Simulator, dan Homebrew. Buka Xcode sekali untuk menyelesaikan instalasi.

```sh
git clone https://github.com/johnd-creator/kojaya-ios.git
cd kojaya-ios
brew install xcodegen
bash scripts/check.sh
open Kojaya.xcodeproj
```

Pilih skema **Kojaya**, pilih simulator iPhone lalu tekan **⌘R**. Pilih skenario **Berhasil** dan coba `demo@example.org` dengan kata sandi fiktif. Buka Simpanan, kembali ke beranda lalu pilih **Keluar**. Ulangi dengan skenario **Timeout**.

Untuk menjalankan alur otomatis dan mengambil screenshot demo di Mac, gunakan `bash scripts/ui-test.sh`. Lihat [petunjuk simulator dan QA](docs/qa.md) serta [build dengan aset Android](docs/plan/P01-aset.md).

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
