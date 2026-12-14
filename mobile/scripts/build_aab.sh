#!/bin/bash
#
# Builds a release App Bundle (.aab) for Google Play, safely.
#
#   1. Refuses to build without the Play upload key (~/.edulinky-keys/). The
#      Gradle config would otherwise fall back to the debug key, and Play
#      Console rejects a debug-signed bundle.
#   2. VERIFIES the bundle is signed with the upload key before declaring
#      success, so a wrongly signed bundle never reaches Play Console.
#   3. With SENTRY_AUTH_TOKEN set, uploads the Dart debug symbols to Sentry
#      (same release name as iOS: com.edulinky.app@version+build).
#
# Usage:
#   bash scripts/build_aab.sh
#
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$DIR"

KEYS="$HOME/.edulinky-keys"
DEFINES="dart_defines.json"
KEYTOOL="/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"
[ -x "$KEYTOOL" ] || KEYTOOL="keytool"

# --- preflight ---------------------------------------------------------------
if [ ! -f "$KEYS/key.properties" ] || [ ! -f "$KEYS/upload-keystore.p12" ]; then
  echo "✗ Play upload key not found in $KEYS (key.properties + upload-keystore.p12)."
  echo "  Restore both files from your backup. Never generate a new one: Play"
  echo "  only accepts bundles signed with the registered upload key."
  exit 1
fi
if [ ! -f "$DEFINES" ]; then
  echo "✗ $DEFINES not found (holds the RevenueCat SDK keys and Sentry DSN). Create it first."
  exit 1
fi

# --- clean -------------------------------------------------------------------
echo "▸ Cleaning…"
flutter clean >/dev/null
rm -rf build

# --- build -------------------------------------------------------------------
SYMBOL_FLAGS=()
if [ -n "${SENTRY_AUTH_TOKEN:-}" ]; then
  SYMBOL_FLAGS=(--split-debug-info=build/debug-info)
else
  echo "⚠ SENTRY_AUTH_TOKEN not set — building without the Sentry symbol upload."
fi

echo "▸ Building release App Bundle…"
flutter build appbundle --release --dart-define-from-file="$DEFINES" ${SYMBOL_FLAGS[@]+"${SYMBOL_FLAGS[@]}"}

AAB="build/app/outputs/bundle/release/app-release.aab"
if [ ! -f "$AAB" ]; then
  echo "✗ No bundle produced."
  exit 1
fi

# --- verify the signing key ---------------------------------------------------
PW="$(grep '^storePassword=' "$KEYS/key.properties" | cut -d= -f2-)"
ALIAS="$(grep '^keyAlias=' "$KEYS/key.properties" | cut -d= -f2-)"
want="$("$KEYTOOL" -list -v -keystore "$KEYS/upload-keystore.p12" -alias "$ALIAS" -storepass "$PW" \
  | awk '/SHA256:/{print $2; exit}')"
got="$("$KEYTOOL" -printcert -jarfile "$AAB" | awk '/SHA256:/{print $2; exit}')"
if [ -z "$want" ] || [ "$want" != "$got" ]; then
  echo "✗ Bundle is NOT signed with the upload key (got: ${got:-none}). Do not upload."
  exit 1
fi
echo "✓ Signed with the upload key"

# --- Sentry symbols ----------------------------------------------------------
if [ -n "${SENTRY_AUTH_TOKEN:-}" ]; then
  echo "▸ Uploading debug symbols to Sentry…"
  dart run sentry_dart_plugin
fi

echo
echo "✓ App Bundle ready: $AAB"
echo "  Upload it in Play Console → Test and release → (track) → Create new release."
