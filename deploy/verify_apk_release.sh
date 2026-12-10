#!/usr/bin/env bash
# ======================================================================
# Penegak aturan pra-publish APK SNDQ.
#
# Menolak APK yang: membawa base URL emulator (10.0.2.2 / localhost),
# tidak memuat URL produksi, versi tidak sesuai, atau signer berbeda
# dari rilis yang beredar. Lihat deploy/DEPLOYMENT-RULES.md (aturan emas #1,#3,#5).
#
# Pemakaian:
#   bash deploy/verify_apk_release.sh <apk> <versionName> <versionCode>
#   bash deploy/verify_apk_release.sh app-release.apk 1.0.17 32
#
# Exit 0 = lulus (aman dipublikasikan), non-zero = tolak.
# ======================================================================
set -euo pipefail

APK="${1:-}"
VER_NAME="${2:-}"
VER_CODE="${3:-}"

if [ -z "$APK" ] || [ ! -f "$APK" ]; then
  echo "GAGAL: APK tidak ditemukan: '${APK}'. Pemakaian: $0 <apk> <versionName> <versionCode>" >&2
  exit 2
fi

# Lokasi tool Android (Windows-hosted SDK dari WSL). Bisa dioverride via env.
BT="${ANDROID_BUILD_TOOLS:-/mnt/c/Users/user/AppData/Local/Android/Sdk/build-tools/35.0.0}"
AAPT2="$BT/aapt2"
APKSIGNER="$BT/apksigner"
EXPECTED_SIGNER_SHA256="af3c67a92f17b1b5d128b4113b88d9573f53bc872b1acf1283393c8a3d627ec7"
PROD_URL="https://sndq.pexita.org/api/v1"

fail=0
ok()   { printf '  OK   %s\n' "$1"; }
bad()  { printf '  GAGAL %s\n' "$1"; fail=1; }

echo "== APK: $APK"
echo "== size: $(stat -c '%s' "$APK") bytes"
echo "== sha256: $(sha256sum "$APK" | awk '{print $1}')"

# --- 1. Versi (aapt2, fallback ke nama berkas) ---
echo "-- versi"
if [ -x "$AAPT2" ] || [ -f "$AAPT2" ]; then
  badging="$("$AAPT2" dump badging "$APK" 2>/dev/null | head -1 || true)"
  got_code="$(printf '%s' "$badging" | sed -n "s/.*versionCode='\([^']*\)'.*/\1/p")"
  got_name="$(printf '%s' "$badging" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")"
  if [ -n "$VER_CODE" ] && [ "$got_code" != "$VER_CODE" ]; then
    bad "versionCode APK=$got_code, diharapkan=$VER_CODE"
  else
    ok "versionCode=$got_code"
  fi
  if [ -n "$VER_NAME" ] && [ "$got_name" != "$VER_NAME" ]; then
    bad "versionName APK=$got_name, diharapkan=$VER_NAME"
  else
    ok "versionName=$got_name"
  fi
else
  bad "aapt2 tidak ditemukan di $AAPT2 (set ANDROID_BUILD_TOOLS)"
fi

# --- 2. Signer ---
echo "-- signer"
if [ -f "$APKSIGNER" ]; then
  signer="$( "$APKSIGNER" verify --print-certs "$APK" 2>/dev/null | sed -n 's/.*certificate SHA-256 digest: //p' | head -1 || true)"
  if [ "$signer" = "$EXPECTED_SIGNER_SHA256" ]; then
    ok "signer SHA-256 cocok ($signer)"
  else
    bad "signer SHA-256=$signer, diharapkan=$EXPECTED_SIGNER_SHA256 (APK tak bisa update di atas versi lama)"
  fi
else
  bad "apksigner tidak ditemukan di $APKSIGNER"
fi

# --- 3. Base URL tertanam (libapp.so) ---
echo "-- base URL tertanam"
LIBSO="$(unzip -Z1 "$APK" 2>/dev/null | grep -m1 'libapp\.so$' || true)"
if [ -z "$LIBSO" ]; then
  bad "tidak menemukan libapp.so di APK (bukan APK Flutter AOT?)"
else
  strings_out="$(unzip -p "$APK" "$LIBSO" 2>/dev/null | strings 2>/dev/null || true)"

  # Catatan: jangan pakai `printf ... | grep -q` di bawah `set -o pipefail` —
  # grep -q keluar lebih awal saat match, printf kena SIGPIPE, pipefail
  # menganggap pipeline gagal. Cocokkan substring langsung pada variabel.
  if [[ "$strings_out" == *"10.0.2.2:3000"* || "$strings_out" == *"localhost:3000"* ]]; then
    bad "APK memuat base URL emulator/localhost (10.0.2.2 / localhost:3000) — akan gagal login & cek update di perangkat asli"
  else
    ok "tidak ada base URL emulator/localhost"
  fi

  if [[ "$strings_out" == *"$PROD_URL"* ]]; then
    ok "memuat URL produksi $PROD_URL"
  else
    bad "APK TIDAK memuat URL produksi $PROD_URL (kemungkinan build tanpa --dart-define)"
  fi
fi

echo
if [ "$fail" -ne 0 ]; then
  echo "RESULT: DITOLAK — jangan publikasikan APK ini." >&2
  exit 1
fi
echo "RESULT: LULUS — APK aman dipublikasikan."