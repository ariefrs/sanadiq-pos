#!/usr/bin/env bash
# Unduh aset Drift untuk target web/PWA ke folder web/.
# Jalankan sekali setelah `flutter pub get` (versi mengikuti pubspec.lock).
set -euo pipefail

cd "$(dirname "$0")/.."

DRIFT_VERSION=$(python3 - <<'EOF'
import re
txt = open('pubspec.lock').read()
m = re.search(r'\n  drift:\n(?:.*\n)*?    version: "([^"]+)"', txt)
print(m.group(1) if m else '')
EOF
)

SQLITE3_VERSION=$(python3 - <<'EOF'
import re
txt = open('pubspec.lock').read()
m = re.search(r'\n  sqlite3:\n(?:.*\n)*?    version: "([^"]+)"', txt)
print(m.group(1) if m else '')
EOF
)

if [ -z "$DRIFT_VERSION" ] || [ -z "$SQLITE3_VERSION" ]; then
  echo "Gagal membaca versi drift/sqlite3 dari pubspec.lock" >&2
  exit 1
fi

echo "drift=$DRIFT_VERSION sqlite3=$SQLITE3_VERSION"

DRIFT_PKG="$HOME/.pub-cache/hosted/pub.dev/drift-$DRIFT_VERSION"
if [ ! -f "$DRIFT_PKG/drift_worker.js" ]; then
  echo "drift_worker.js tidak ditemukan di $DRIFT_PKG" >&2
  exit 1
fi

cp "$DRIFT_PKG/drift_worker.js" web/drift_worker.js
echo "✓ web/drift_worker.js"

curl -sL -o web/sqlite3.wasm \
  "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-$SQLITE3_VERSION/sqlite3.wasm"
echo "✓ web/sqlite3.wasm"

ls -lh web/sqlite3.wasm web/drift_worker.js
