# Alur kontribusi

Mulai dari [aturan repo](AGENTS.md). Satu PR menangani satu perubahan yang dapat diuji.

```sh
git switch main
git pull --ff-only
git switch -c feat/ios-01-login-response
# Setelah implementasi
bash scripts/check.sh
git status --short
git diff --check
git add -p
# Tambahkan file baru secara eksplisit dengan git add <path>
git diff --cached
git diff --cached --check
git commit -m "Decode member login response with optional session"
git push -u origin HEAD
```

Buka PR ke `main`. Sertakan hasil tes, bukti visual untuk perubahan layar, serta cara mengulang kegagalan. Minta reviewer memeriksa perubahan izin, autentikasi, atau nominal. Tunggu CI hijau dan review sebelum merge.

Bila menemukan rahasia di riwayat publik, segera hubungi pengelola secara privat untuk pencabutan dan rotasi. Hindari menyalin nilainya ke issue atau PR.
