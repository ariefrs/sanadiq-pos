#!/usr/bin/env bash
# ======================================================================
# Verifikasi pasca-deploy SNDQ.
#
#   bash deploy/verify_live.sh --apk     # manifest == APK live == build lokal
#   bash deploy/verify_live.sh --admin   # main.dart.js live == build lokal, base href
#   bash deploy/verify_live.sh --all
#
# Exit 0 = lulus. Lihat deploy/DEPLOYMENT-RULES.md (aturan emas #5).
# ======================================================================
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="${1:---all}"
BASE="https://sndq.pexita.org"
fail=0
ok()  { printf '  OK    %s\n' "$1"; }
bad() { printf '  GAGAL %s\n' "$1"; fail=1; }

check_apk() {
  echo "== APK =="
  local manifest="$("${CURL:-curl}" -fsS -H 'Cache-Control: no-cache' "$BASE/apk/version.json")" || { bad "manifest tak terbaca"; return; }
  python3 -c "import json,sys; d=json.loads(sys.argv[1]); print('  manifest: %s+%s, sha256=%s' % (d['versionName'], d['versionCode'], d['sha256'][:16]))" "$manifest" || bad "manifest bukan JSON valid"

  local m_sha m_size
  m_sha="$(python3 -c "import json,sys; print(json.loads(sys.argv[1])['sha256'])" "$manifest")"
  m_size="$(python3 -c "import json,sys; print(json.loads(sys.argv[1])['size'])" "$manifest")"

  local live_sha live_size
  live_sha="$("${CURL:-curl}" -fsS -H 'Cache-Control: no-cache' "$BASE/apk/sndq.apk" | sha256sum | awk '{print $1}')" || { bad "APK live tak terbaca"; return; }
  live_size="$("${CURL:-curl}" -fsSI "$BASE/apk/sndq.apk" | sed -n 's/^[Cc]ontent-[Ll]ength: *\([0-9]*\).*/\1/p' | tr -d '\r')"

  [ "$m_sha" = "$live_sha" ] && ok "manifest sha256 == APK live" || bad "sha256 manifest != APK live"
  [ "$m_size" = "$live_size" ] && ok "size manifest == APK live ($live_size)" || bad "size: manifest=$m_size live=$live_size"

  local ctype
  ctype="$("${CURL:-curl}" -fsSI "$BASE/apk/sndq.apk" | sed -n 's/^[Cc]ontent-[Tt]ype: *//p' | tr -d '\r')"
  case "$ctype" in
    application/vnd.android.package-archive*) ok "content-type APK benar" ;;
    *) bad "content-type APK: $ctype" ;;
  esac

  local local_apk="$ROOT/application/mobile/build/app/outputs/flutter-apk/app-release.apk"
  if [ -f "$local_apk" ]; then
    local local_sha; local_sha="$(sha256sum "$local_apk" | awk '{print $1}')"
    [ "$local_sha" = "$live_sha" ] && ok "sha256 build lokal == APK live" || bad "build lokal ($local_sha) != APK live ($live_sha) — deploy belum memakai build terbaru"
  else
    echo "  info  APK build lokal tidak ada, lewati pembandingan lokal"
  fi

  # manifest kedua lokasi
  local root_manifest
  root_manifest="$("${CURL:-curl}" -fsS -H 'Cache-Control: no-cache' "$BASE/version.json")" || true
  if [ -n "$root_manifest" ]; then
    python3 -c "import json,sys; d=json.loads(sys.argv[1]); print('  manifest@root: %s+%s' % (d['versionName'], d['versionCode']))" "$root_manifest" || bad "manifest@root invalid"
  fi
}

check_admin() {
  echo "== ADMIN =="
  local base_href
  base_href="$("${CURL:-curl}" -fsS "$BASE/admin/" | sed -n 's/.*<base href="\([^"]*\)".*/\1/p' | head -1)"
  [ "$base_href" = "/admin/" ] && ok "base href = /admin/" || bad "base href = '$base_href' (harus /admin/)"

  local live_sha
  live_sha="$("${CURL:-curl}" -fsS -H 'Cache-Control: no-cache' "$BASE/admin/main.dart.js" | sha256sum | awk '{print $1}')" || { bad "main.dart.js live tak terbaca"; return; }
  local local_js="$ROOT/application/admin/build/web/main.dart.js"
  if [ -f "$local_js" ]; then
    local local_sha; local_sha="$(sha256sum "$local_js" | awk '{print $1}')"
    [ "$local_sha" = "$live_sha" ] && ok "hash main.dart.js live == build lokal" || bad "main.dart.js live ($live_sha) != build lokal ($local_sha)"
  else
    echo "  info  admin build/web/main.dart.js tidak ada, lewati pembandingan lokal"
  fi
}

case "$MODE" in
  --apk)   check_apk ;;
  --admin) check_admin ;;
  --all)   check_apk; echo; check_admin ;;
  *) echo "Pemakaian: $0 [--apk|--admin|--all]" >&2; exit 2 ;;
esac

echo
[ "$fail" -eq 0 ] && echo "RESULT: LULUS" || { echo "RESULT: ADA MASALAH" >&2; exit 1; }