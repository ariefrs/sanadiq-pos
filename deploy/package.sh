#!/usr/bin/env bash
# ======================================================================
# SNDQ — Kemas rilis untuk deploy via File Manager cPanel (tanpa SSH).
#
# PENTING (CageFS Hostinger): web PHP hanya bisa melihat isi public_html.
# Direktori di LUAR document root TIDAK terlihat oleh web, jadi core CI4
# HARUS berada DI DALAM document root (subfolder) — bukan sibling-nya.
# Core ditaruh di <docroot>/core/ dan dilindungi .htaccess deny-all.
# ======================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BACKEND="$ROOT/application/backend"
ADMIN="$ROOT/application/admin"
OUT="$ROOT/deploy/out"

# Nama subfolder core DI DALAM document root.
CORE_DIR="core"

# Path dari document root (tempat index.php) ke app/Config/Paths.php.
# core di <docroot>/core/ -> tinggal subfolder, tanpa "../".
PATHS_REL="${CORE_DIR}/app/Config/Paths.php"

rm -rf "$OUT"
mkdir -p "$OUT/stage/docroot"

echo "==> 1. Build admin web (bila belum ada)"
if [ ! -f "$ADMIN/build/web/index.html" ]; then
  (cd "$ADMIN" && flutter build web --release \
    --base-href /admin/ --no-web-resources-cdn --dart-define=API_BASE_URL=/api/v1)
else
  echo "    build/ sudah ada, lewati build"
fi

echo "==> 2. Susun document root (public + admin + apk)"
cp -r "$BACKEND/public/." "$OUT/stage/docroot/"
cp -r "$ADMIN/build/web/." "$OUT/stage/docroot/admin/"
cp "$ADMIN/deploy/admin.htaccess" "$OUT/stage/docroot/admin/.htaccess"
mkdir -p "$OUT/stage/docroot/apk"
cp "$ROOT/deploy/apk.htaccess" "$OUT/stage/docroot/apk/.htaccess"

echo "==> 3. Salin core CI4 ke docroot/core (tanpa secret & runtime)"
mkdir -p "$OUT/stage/docroot/$CORE_DIR"
(
  cd "$BACKEND"
  tar -cf - . \
    --exclude 'public' \
    --exclude '.env' --exclude 'env' \
    --exclude 'tests' --exclude 'builds' \
    --exclude '.git' \
    --exclude 'writable/cache' --exclude 'writable/logs' --exclude 'writable/session' \
    --exclude 'writable/debugbar' --exclude 'writable/uploads' \
  | tar -xf - -C "$OUT/stage/docroot/$CORE_DIR"
)
# subdir writable yang dibutuhkan CI4 saat boot
mkdir -p "$OUT/stage/docroot/$CORE_DIR/writable"/{cache,logs,session,debugbar,uploads}
# kunci akses web ke seluruh core (termasuk .env)
printf 'Require all denied\n' > "$OUT/stage/docroot/$CORE_DIR/.htaccess"

echo "==> 4. Patch index.php (pathsConfig -> core) dan .htaccess (pengecualian /admin)"
python3 - "$OUT/stage/docroot/index.php" "$PATHS_REL" <<'PY'
import sys
path, rel = sys.argv[1], sys.argv[2]
s = open(path).read()
old = "require FCPATH . '../app/Config/Paths.php';"
new = "require FCPATH . '" + rel + "';"
assert old in s, "baris $pathsConfig tidak ditemukan di index.php"
open(path, 'w').write(s.replace(old, new, 1))
print("    index.php: pathsConfig ->", rel)
PY

python3 - "$OUT/stage/docroot/.htaccess" <<'PY'
import sys
path = sys.argv[1]
s = open(path).read()
rule = "RewriteRule ^([\\s\\S]*)$ index.php/$1 [L,NC,QSA]"
cond = "RewriteCond %{REQUEST_URI} !^/admin(/|$)\n\t" + rule
if rule in s:
    open(path, 'w').write(s.replace(rule, cond, 1))
    print("    .htaccess: pengecualian /admin ditambahkan")
else:
    print("    .htaccess: sudah terpatch")
PY

echo "==> 5. Zip document root"
(cd "$OUT/stage" && zip -qr "../sanadiq.zip" docroot)

echo ""
echo "Selesai. Unggah via File Manager:"
echo "  sanadiq.zip -> extract isi folder 'docroot' ke /home/USER/public_html/sanadiq/"
echo "  lalu upload .env (isi dari .env.production.example) ke /home/USER/public_html/sanadiq/core/.env"
echo ""
ls -lh "$OUT"/*.zip