# Deploy SNDQ ke Hostinger — tanpa SSH (File Manager + phpMyAdmin)

> **Aturan deployment lengkap** (target server, aturan emas, alur rilis APK &
> admin, checklist, dan pelajaran insiden) ada di
> [`deploy/DEPLOYMENT-RULES.md`](DEPLOYMENT-RULES.md). Baca itu dulu sebelum
> merilis. Skrip penegak: `deploy/verify_apk_release.sh` (pra-publish APK) dan
> `deploy/verify_live.sh` (pasca-deploy).

SSH tidak tersedia, jadi rilis di-upload sebagai ZIP lewat File Manager dan
database diimpor lewat phpMyAdmin. Tidak butuh kredensial SSH.

## Konfirmasi domain & path (sudah pasti)

Dari cPanel → Domains:

| Domain | Document Root |
|---|---|
| `sndq.pexita.org` | `/home/u1776265/public_html/sanadiq` |

Jadi akun = `u1776265`, domain aplikasi = `sndq.pexita.org`, document root =
`/home/u1776265/public_html/sanadiq`. (`ar-rasyid.net` adalah domain utama
akun, bukan lokasi aplikasi kita.)

Layout target:

```
/home/u1776265/
  sanadiq-backend/          ← core CI4 (ZIP 1, DI LUAR public_html — jangan
    app/  vendor/  writable/  spark  composer.json  .env      taruh di public_html)
  public_html/
    sanadiq/                ← document root subdomain sndq.pexita.org
      index.php  .htaccess  ← front controller + rewrite (ZIP 2)
      admin/                ← Flutter Web admin (/admin)
      apk/                  ← APK + version.json (opsional)
```

`index.php` sudah di-patch agar `$pathsConfig` menunjuk
`../../sanadiq-backend/app/Config/Paths.php` (naik 2 tingkat dari `sanadiq/`
ke home `u1776265`, lalu masuk `sanadiq-backend/`).

## Prasyarat

1. PHP **8.2+** (hPanel → Advanced → Select PHP Version; aplikasi menolak di bawah 8.2).
2. Database + user dibuat di cPanel → **MySQL Databases** (catat nama DB, user, password).
3. Ekstensi PHP aktif: `mysqli`, `mbstring`, `intl`, `curl`, `openssl`.

## Langkah

### 1. Kemas rilis (di komputer lokal)

```bash
cd deploy
chmod +x package.sh && ./package.sh
```

Hasil di `deploy/out/`:
- `sanadiq-backend.zip` — core CI4.
- `sanadiq-public.zip` — front controller + `.htaccess` + `admin/` + `apk/`.

Catatan: `index.php` di dalam ZIP sudah di-patch agar `$pathsConfig` menunjuk
`../../sanadiq-backend/app/Config/Paths.php` (core di luar docroot). Bila struktur
foldermu beda, edit variabel `PATHS_REL` di `package.sh` lalu jalankan ulang.

### 2. Siapkan `.env` produksi

Salin `deploy/.env.production.example` → `.env`, isi:
- `app.baseURL` — domain final (mis. `https://sndq.pexita.org/`).
- `database.default.*` — dari MySQL Databases.
- `JWT_SECRET` — `openssl rand -hex 32`.
- `PAYMENT_WEBHOOK_SECRET` — samakan dengan secret di penyedia pembayaran.

### 3. Upload & extract (File Manager)

1. cPanel → **File Manager** → atur ke **Home Directory** (`/home/u1776265/`).
2. Buat folder `sanadiq-backend` (di samping `public_html`, BUKAN di dalamnya).
3. Upload `sanadiq-backend.zip` → extract ke `/home/u1776265/sanadiq-backend/`, lalu upload `.env` ke dalam `sanadiq-backend/`.
4. Upload `sanadiq-public.zip` → extract isi folder `public/` ke `/home/u1776265/public_html/sanadiq/`. Pastikan `index.php` berada LANGSUNG di `sanadiq/`, bukan di subfolder tambahan.

Jangan upload `tests/`, `.env` lokal, atau folder runtime — itu sudah dikecualikan `package.sh`.

### 4. Import database (phpMyAdmin)

cPanel → phpMyAdmin → pilih DB produksi → Import, dengan urutan:
1. `sql/db_schema.sql`
2. `sql/2026-12-04_admin_notifications.sql`
3. `deploy/seed-superadmin.sql` (buat akun Super Admin — GANTI password bawaannya)

### 5. Izin folder writable

File Manager → klik kanan `sanadiq-backend/writable/` → Permissions → `755`
(atau `777` bila perlu) — CI4 menulis cache/log/session/upload di sana.

### 6. Verifikasi

```bash
# API hidup & versi benar
curl -s https://<DOMAIN>/api/v1/topup/packages | head -c 300

# login Super Admin
curl -s -X POST https://<DOMAIN>/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@sanadiq.local","password":"admin12345"}'

# admin PWA (base href)
curl -s https://<DOMAIN>/admin/ | grep -o 'base href="[^"]*"'
```

Login di browser → pastikan dashboard admin menampilkan KPI nyata.

## Distribusi APK + Self-Update (tanpa Play Store)

Aplikasi Android punya **self-update**: dicek otomatis saat dibuka (paralel
dengan splash), plus tombol manual "Cek Pembaruan" di Pengaturan. Klien membaca
`version.json`, membandingkan `versionCode` integer, dan menawarkan unduhan lewat
browser bila server lebih baru. `minVersionCode`/`force` membuat pembaruan wajib.

1. Naikkan `versionCode` di `pubspec.yaml` SEBELUM build — sekarang `0.1.0+14`,
   rilis berikutnya minimal `+15`. Samakan juga `appVersion`/`buildNumber` di
   `lib/core/config/app_config.dart`.
2. Build APK produksi:
   ```bash
   cd application/mobile
   flutter build apk --release \
     --dart-define=API_BASE_URL=https://sndq.pexita.org/api/v1
   ```
3. Upload APK (rename `sndq.apk`) + `deploy/apk.htaccess` → `.htaccess` ke
   `public_html/sanadiq/apk/`.
4. Tulis `public_html/sanadiq/apk/version.json` (template `deploy/version.json.example`),
   isi `url` absolut, `size`, dan `sha256`:
   ```bash
   sha256sum app-release.apk   # untuk field "sha256"
   ```
5. Verifikasi yang benar-benar diterima pengguna:
   ```bash
   curl -sSI https://sndq.pexita.org/apk/version.json | head
   curl -sI  https://sndq.pexita.org/apk/sndq.apk | grep -i content-type
   ```
6. Jangan pernah ganti keystore `sanadiq-release.jks` / `applicationId` — APK
   yang ditandatangani kunci berbeda tidak bisa diinstal di atas versi lama
   (jalur self-update mati untuk semua pengguna yang sudah terpasang).

Cara kerja klien (sudah dikerjakan): `lib/core/update/app_update_service.dart`
menurunkan URL manifest dari `API_BASE_URL` (`.../api/v1` → `.../apk/version.json`),
membaca `versionCode` terpasang dari `PackageManager` (`package_info_plus.buildNumber`),
dan menganggap semua kegagalan jaringan/parse sebagai "tidak ada pembaruan" —
manifest yang mati tidak pernah memblokir startup.