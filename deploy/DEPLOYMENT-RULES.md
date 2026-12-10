# Aturan Deployment SNDQ

Dokumen ini adalah **sumber kebenaran** untuk cara men-deploy SNDQ (backend
CodeIgniter 4, admin Flutter Web, dan APK Android) ke produksi.
Tujuannya satu tempat yang mencatat aturan yang harus dipatuhi setiap rilis, bukan pengetahuan yang hanya ada di kepala.

Aturan di bawah bukan preferensi — sebagian besar adalah hasil insiden nyata
(lihat bagian "Pelajaran dari Insiden"). Kalau ragu, ikuti dokumen ini dan
`deploy/README.md`, jangan mengarang jalan pintas.

## Ringkasan target

| Hal             | Nilai                                                              |
| --------------- | ------------------------------------------------------------------ |
| Domain aplikasi | `https://sndq.pexita.org`                                          |
| API base URL    | `https://sndq.pexita.org/api/v1`                                   |
| Akun & host     | `u1776265@185.229.118.133`                                         |
| Port SSH        | `65002`                                                            |
| Kunci SSH       | `~/.ssh/sanadiq-hostinger`                                         |
| Document root   | `/home/u1776265/public_html/sanadiq`                               |
| Core CI4        | `<docroot>/core` (DI DALAM docroot — CageFS)                       |
| Admin web       | `<docroot>/admin/` (base href `/admin/`)                           |
| APK + manifest  | `<docroot>/apk/` **dan** `<docroot>/` (dua lokasi)                 |
| Backup admin    | `~/admin_backups/`                                                 |
| Backup APK      | `~/apk_backups/`                                                   |
| Package Android | `org.pexita.sanadiq.pos`                                           |
| Signer SHA-256  | `af3c67a92f17b1b5d128b4113b88d9573f53bc872b1acf1283393c8a3d627ec7` |

Perintah dasar:

```bash
ssh -p 65002 -i ~/.ssh/sanadiq-hostinger u1776265@185.229.118.133
scp -P 65002 -i ~/.ssh/sanadiq-hostinger <file> u1776265@185.229.118.133:/tmp/
```

## Aturan emas (tidak boleh dilanggar)

1. **APK rilis WAJIB dibangun dengan `--dart-define=API_BASE_URL=https://sndq.pexita.org/api/v1`.**
   Tanpa itu, `AppConfig.apiBaseUrl` jatuh ke `http://10.0.2.2:3000/api/v1`
   (loopback emulator) → perangkat asli gagal login ("waktu koneksi habis")
   **dan** cek update mati total (manifest `http://10.0.2.2:3000/apk/version.json`
   tak terjangkau). Ini penyebab insiden 1.0.15/1.0.16.
2. **Naikkan `versionCode` SEBELUM build**, dan samakan `appVersion`/`buildNumber`
   di `lib/core/config/app_config.dart` dengan `version:` di `pubspec.yaml`.
   `versionCode` di `version.json` harus > versi terpasang agar self-update jalan.
3. **Jangan pernah ganti keystore (`*.jks`) atau `applicationId`.** APK dengan
   kunci berbeda tidak bisa dipasang di atas versi lama → jalur self-update mati
   untuk semua pengguna yang sudah terpasang. Signer wajib tetap `af3c67a9…27ec7`.
4. **Deploy atomik, backup dulu.** Upload ke `/tmp`, ekstrak di samping folder
   live, `mv` folder lama → `.bak.<ts>`, `mv` baru → live, `chmod -R a+rX`.
   Jangan pernah untar/timpa langsung ke folder live.
5. **Verifikasi artefak, bukan exit code.** Hash live harus sama dengan build
   lokal; manifest live harus sama dengan APK live; base URL di `libapp.so` harus
   produksi (bukan `10.0.2.2`/`localhost`). Pakai `deploy/verify_apk_release.sh`
   dan `deploy/verify_live.sh`.
6. **Rahasia tidak boleh di-commit.** `*.jks`, `key.properties`, `.env`,
   password DB, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_WEBHOOK_SECRET`, `JWT_SECRET`,
   `PAYMENT_WEBHOOK_SECRET`. Repo hanya memuat contoh (`*.example`).
7. **Jangan ubah data produksi pengguna** (invoice asli, saldo, password admin)
   tanpa izin eksplisit. Data uji selalu dihapus setelah selesai.
8. **Jangan aktifkan ulang cron `mail:process`** tanpa izin eksplisit pengguna.

## Deploy backend + admin web

Build admin web (same-origin, base href `/admin/`):

```bash
cd application/admin
flutter build web --release --base-href /admin/ --dart-define=API_BASE_URL=/api/v1
```

Kemas & deploy backend: lihat `deploy/package.sh` dan `deploy/README.md`
(alur File Manager cPanel). Untuk deploy admin via SSH:

```bash
ts=$(date +%Y%m%d-%H%M%S)
tar -czf /tmp/admin.tgz -C application/admin/build/web .
scp -P 65002 -i ~/.ssh/sanadiq-hostinger /tmp/admin.tgz u1776265@185.229.118.133:/tmp/
ssh -p 65002 -i ~/.ssh/sanadiq-hostinger u1776265@185.229.118.133 "
set -e
cd ~/public_html/sanadiq
mkdir -p ~/admin_backups
cp -a admin ~/admin_backups/admin-before-<fitur>.$ts
mkdir -p /tmp/admin.new && tar -xzf /tmp/admin.tgz -C /tmp/admin.new
chmod -R a+rX /tmp/admin.new
mv admin admin.old.$ts && mv /tmp/admin.new admin && rm -rf admin.old.$ts
echo DEPLOYED
"
```

Verifikasi: `bash deploy/verify_live.sh --admin` (hash `main.dart.js` live ==
build lokal, base href `/admin/`).

## Rilis APK + self-update

Urutan yang benar (jangan diacak):

1. **Bump versi** — `pubspec.yaml` `version: X.Y.Z+N` **dan**
   `lib/core/config/app_config.dart` (`appVersion`, `buildNumber`).
2. **Build APK** dengan base URL produksi eksplisit:
   ```bash
   cd application/mobile
   flutter build apk --release \
     --dart-define=API_BASE_URL=https://sndq.pexita.org/api/v1
   ```
   Build di WSL wajib dijalankan sebagai background job (butuh ~5–8 menit).
3. **Verifikasi pra-publish** — wajib lulus sebelum unggah:
   ```bash
   bash deploy/verify_apk_release.sh application/mobile/build/app/outputs/flutter-apk/app-release.apk X.Y.Z N
   ```
   Skrip ini menolak APK yang membawa `10.0.2.2`/`localhost`, versi salah, atau
   signer berbeda.
4. **Perbarui `deploy/version.json`**: `versionName`, `versionCode`, `size`,
   `sha256` (dari `sha256sum` APK), dan changelog. `url` tetap absolut
   `https://sndq.pexita.org/apk/sndq.apk`.
5. **Unggah & pasang di DUA lokasi** (`apk/sndq.apk` + `apk/version.json`, dan
   `sndq.apk` + `version.json` di docroot). Backup APK lama ke `~/apk_backups/`.
6. **Verifikasi pasca-deploy**:
   ```bash
   bash deploy/verify_live.sh --apk
   ```
   Manifest live == APK live == build lokal (sha256), content-type
   `application/vnd.android.package-archive`.

`version.json` harus tetap kompatibel dengan klien: klien menurunkan URL manifest
dari `API_BASE_URL` (`…/api/v1` → `…/apk/version.json`) dan membandingkan
`versionCode`.

### Catatan penting soal self-update

- APK yang base URL-nya salah (mis. `10.0.2.2`) **tidak akan pernah** menerima
  notifikasi update, karena manifest-nya tak terjangkau. Satu-satunya jalan
  adalah instal manual sekali dari `https://sndq.pexita.org/apk/sndq.apk`.
  Setelah APK benar terpasang, self-update normal lagi.
- Jangan andalkan `keytool` untuk memeriksa signer; hasilnya "Not a signed jar
  file". Pakai `apksigner`:
  ```bash
  /mnt/c/Users/user/AppData/Local/Android/Sdk/build-tools/35.0.0/apksigner \
    verify --print-certs <apk>
  ```

## Backend: konfigurasi yang sering terlewat

- **Zona waktu**: `.env` di server WAJIB punya `app.appTimezone = 'Asia/Jakarta'`.
  Tanpa itu `date()` menghasilkan UTC dan kolom waktu (mis. `uploaded_at`)
  tercatat 7 jam lebih awal. Jangan menggeser data sebagai pengganti perbaikan
  akar.
- **Parser env**: CI4 membaca `.env` dengan `system/Config/DotEnv.php` (toleran
  spasi di sekitar `=` dan kutip). Tidak perlu `phpdotenv`; jangan grep dengan
  pola `^KEY=` yang ketat untuk menyimpulkan sebuah key "kosong".
- **Bootstrap CLI**: core di `core/` (CageFS) — bootstrap `spark` via SSH bisa
  gagal. PHP CLI tersedia di `/opt/alt/php85/usr/bin/php`.
- Akses DB: `export MYSQL_PWD='<rahasia>'` (jangan pernah ditulis ke file yang
  di-commit), user `u1776265_admin`, DB `u1776265_sndq`.

## Checklist rilis

Pra-rilis:

- [ ] `flutter analyze` bersih pada app yang diubah (info gaya lama boleh).
- [ ] Uji relevan lulus (widget/unit). Golden-test lama yang gagal karena font
      environment bukan alasan menahan rilis — tapi pulihkan artefak
      `test/failures/*.png` agar tidak ikut ter-commit.
- [ ] Versi di-bump (pubspec + app_config) untuk rilis APK.
- [ ] `verify_apk_release.sh` lulus.
- [ ] Tidak ada rahasia di `git diff` (`git diff | grep -iE 'password|secret|token|BEGIN.*PRIVATE'`).

Pasca-rilis:

- [ ] `verify_live.sh` lulus (admin dan/atau APK).
- [ ] Manifest live versi benar & sha256 cocok.
- [ ] Backup dibuat (`~/admin_backups/`, `~/apk_backups/`).
- [ ] Commit + push (hanya atas permintaan pengguna bila belum-diminta).

## Pelajaran dari insiden

### 1.0.15 / 1.0.16 — base URL emulator masuk produksi

- **Gejala**: pengguna HP asli melihat "Tidak dapat terhubung ke server (waktu
  koneksi habis), Target: `http://10.0.2.2:3000/api/v1/auth/login`".
- **Sebab**: build APK tidak memakai `--dart-define=API_BASE_URL`; `app_config`
  jatuh ke default loopback emulator. Dibuktikan dengan `strings` pada
  `libapp.so` di APK backup server: 1.0.14 = produksi (benar), 1.0.16 = `10.0.2.2`
  (rusak).
- **Akibat berantai**: cek update juga memakai base URL yang sama, jadi APK
  rusak tak pernah menerima notifikasi update.
- **Perbaikan permanen**: default `apiBaseUrl` kini produksi
  (`https://sndq.pexita.org/api/v1`); loopback hanya lewat override eksplisit
  untuk development. Ditambah uji regresi `test/app_config_test.dart` dan aturan
  emas #1 di atas.

## Berkas di direktori ini

| Berkas                    | Fungsi                                                    |
| ------------------------- | --------------------------------------------------------- |
| `DEPLOYMENT-RULES.md`     | Dokumen ini — aturan deployment.                          |
| `README.md`               | Panduan deploy backend via File Manager cPanel.           |
| `package.sh`              | Kemas rilis backend + admin untuk upload manual.          |
| `deploy.env.example`      | Parameter deploy (tanpa rahasia); salin ke `deploy.env`.  |
| `verify_apk_release.sh`   | Penegak aturan pra-publish APK (base URL, versi, signer). |
| `verify_live.sh`          | Verifikasi pasca-deploy (hash, manifest, base href).      |
| `version.json`            | Manifest update yang dipublikasikan (`apk/`).             |
| `version.json.example`    | Template manifest.                                        |
| `.env.production.example` | Template `.env` backend produksi.                         |
| `apk.htaccess`            | Aturan akses untuk folder `apk/`.                         |
| `seed-superadmin.sql`     | Seed akun Super Admin awal.                               |
