# Hari pertama Agy

Ikuti [setup Mac](../README.md). Di Windows, gunakan editor untuk Swift dan Markdown serta cek hasil kompilasi melalui tab Actions. Simulator membutuhkan Mac.

## Telusuri satu interaksi

1. Buka [KojayaApp.swift](../Kojaya/KojayaApp.swift). Temukan layar yang dibuat saat aplikasi dibuka.
2. Di [MemberLoginView](../Kojaya/Features/Auth/MemberLoginView.swift), ikuti tombol **Coba masuk** sampai fungsi `submit()` di [MemberLoginViewModel](../Sources/KojayaCore/MemberLoginViewModel.swift). Telusuri callback `onAuthenticated` di [MemberRootView](../Kojaya/Features/Root/MemberRootView.swift).
3. Baca [MemberLogin](../Sources/KojayaCore/MemberLogin.swift). Mengapa spasi luar email dibuang tetapi spasi kata sandi dipertahankan? Lihat ekspektasi di [tes payload](../Tests/KojayaCoreTests/MemberLoginTests.swift).
4. Jalankan `swift test --filter MemberLoginTests`. Tambahkan kasus baru seperti baris baru di tengah email. Pastikan tes menolak input tersebut.
5. Ulangi [cek manual](qa.md) lalu mulai [P01 · Identitas dan aset](plan/P01-aset.md).

## Jika macet

| Gejala | Langkah |
| --- | --- |
| Xcode hanya menampilkan paket | Jalankan `xcodegen generate` dari root lalu buka Kojaya.xcodeproj |
| File baru tidak muncul | Jalankan ulang XcodeGen setelah menambah, memindahkan atau menghapus file |
| xcodebuild memakai Command Line Tools | Pilih Xcode di Settings → Locations → Command Line Tools dan cek `xcodebuild -version` |
| Simulator tidak tersedia | Pasang runtime iOS di pengaturan Xcode dan pilih perangkat simulator |
| CI gagal | Buka langkah pertama yang merah dan catat perintah serta error pertama yang relevan |
