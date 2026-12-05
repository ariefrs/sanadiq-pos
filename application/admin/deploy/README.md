# Deploy SNDQ Admin (Flutter Web PWA) — subpath `/admin/`

Aplikasi admin di-deploy sebagai folder statis pada subdomain `sndq.pexita.org`,
di path `/admin/` (sama origin dengan API, sehingga tanpa CORS).

## 1. Build

```bash
cd application/admin
flutter build web --release \
  --base-href /admin/ \
  --no-web-resources-cdn \
  --dart-define=API_BASE_URL=/api/v1
```

- `--base-href /admin/` → `<base href="/admin/">` (wajib sama persis dengan path deploy).
- `--no-web-resources-cdn` → CanvasKit dilayani dari host sendiri (tidak tergantung gstatic CDN).
- `API_BASE_URL=/api/v1` → relatif; AppConfig me-resolve ke origin browser
  (`https://sndq.pexita.org/api/v1`). Tanpa `--dart-define`, default ke
  `http://localhost:8080/api/v1` (untuk dev lokal).

## 2. Upload

Struktur target di Hostinger (docroot subdomain dibagi dengan aplikasi lain):

```
public_html/sanadiq/
  index.php            ← front controller CI4 (API /api/v1)
  .htaccess            ← rewrite CI4 + pengecualian /admin (lihat (3))
  admin/               ← isi dari build/web/
    index.html
    main.dart.js
    canvaskit/  assets/  icons/
    manifest.json  flutter_service_worker.js  version.json
    .htaccess          ← dari deploy/admin.htaccess
```

Upload **seluruh isi `build/web/`** ke `public_html/sanadiq/admin/`, lalu rename
`deploy/admin.htaccess` menjadi `.htaccess` di dalam folder `admin/`.

Upload atomik (jangan tumpuk ke folder live): tar.gz → ekstrak ke
`admin.new/` → `mv admin admin.bak.<ts>` → `mv admin.new admin`.

## 3. Pengecualian pada .htaccess root CI4

Root `public_html/sanadiq/.htaccess` (rewrite ke `index.php` CI4) WAJIB
mengecualikan `/admin` agar deep-link Flutter (mis. `/admin/merchants`) tidak
ditangkap router CI4:

```apache
<IfModule mod_rewrite.c>
  RewriteEngine On
  RewriteCond %{REQUEST_FILENAME} !-f
  RewriteCond %{REQUEST_FILENAME} !-d
  RewriteCond %{REQUEST_URI} !^/admin(/|$)     ← baris ini
  RewriteRule ^([\s\S]*)$ index.php/$1 [L,NC,QSA]
</IfModule>
```

## 4. Verifikasi setelah deploy

```bash
# base href harus /admin/
curl -s https://sndq.pexita.org/admin/ | grep -o 'base href="[^"]*"'

# main.dart.js harus terjawab (bukan index.html) & content-type benar
curl -sI https://sndq.pexita.org/admin/main.dart.js | grep -i content-type

# API 200 dari origin yang sama
curl -s -o /dev/null -w '%{http_code}\n' https://sndq.pexita.org/api/v1/topup/packages
```

Login memakai akun Super Admin (`admin@sanadiq.local`). Buka lewat browser nyata
(bukan headless screenshot) lalu pastikan: login sukses → dashboard menampilkan
KPI nyata → menu merchants/packages/invoices/sync-logs/notifications memuat data.

Catatan: PWA butuh HTTPS (subdomain sudah ber-SSL) dan logo/aset tersedia.
Versi build dikompilasi ke `version.json` + hash `flutter_bootstrap.js` — hard-refresh
(Ctrl+Shift+R) setelah redeploy agar browser tidak memakai bundle lama.