#!/bin/bash
#
# Builds a release IPA for TestFlight / App Store, safely.
#
# Folds in the two things that otherwise silently produce a rejected upload on
# this machine:
#
#   1. macOS 26 stamps disallowed xattrs on build output, which fail codesign.
#      The project handles this itself: ios/scripts/codesign-shim (put on PATH
#      by the Flutter build phases) and OTHER_CODE_SIGN_FLAGS in
#      ios/Flutter/*.xcconfig. We also put the shim on PATH here for the
#      archive/export steps xcodebuild runs outside those phases — for this
#      command only, so a second app/team on this Mac is untouched.
#
#   2. `flutter run` on a Simulator populates build/native_assets/ with a
#      *simulator* build of objective_c.framework (from path_provider_foundation),
#      and `flutter build ipa` reuses it — Apple then rejects the arm64 slice as
#      "unsupported platform (simulator)". A hard clean forces a device rebuild,
#      and we VERIFY the platform before declaring success so a bad binary can
#      never reach Transporter.
#
# Usage:
#   bash scripts/build_ipa.sh
#
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$DIR"

WRAPPER="$DIR/ios/scripts/codesign-shim"
DEFINES="dart_defines.json"

# --- preflight ---------------------------------------------------------------
if [ ! -x "$WRAPPER/codesign" ]; then
  echo "✗ codesign shim missing or not executable: $WRAPPER/codesign"
  echo "  It is tracked in git — restore it with: git checkout -- ios/scripts/codesign-shim"
  exit 1
fi
if [ ! -f "$DEFINES" ]; then
  echo "✗ $DEFINES not found (holds the RevenueCat SDK keys). Create it first."
  exit 1
fi

# --- clean (mandatory — see note 2) ------------------------------------------
echo "▸ Cleaning…"
flutter clean >/dev/null
rm -rf build

# --- build -------------------------------------------------------------------
# With SENTRY_AUTH_TOKEN set, Dart debug info is split out and uploaded to
# Sentry (with the iOS dSYMs) so release crash reports are readable. Without
# it the build still works; crashes just symbolicate less well.
SYMBOL_FLAGS=()
if [ -n "${SENTRY_AUTH_TOKEN:-}" ]; then
  SYMBOL_FLAGS=(--split-debug-info=build/debug-info)
else
  echo "⚠ SENTRY_AUTH_TOKEN not set — building without the Sentry symbol upload."
fi

echo "▸ Building release IPA…"
PATH="$WRAPPER:$PATH" flutter build ipa --release --dart-define-from-file="$DEFINES" ${SYMBOL_FLAGS[@]+"${SYMBOL_FLAGS[@]}"}

# --- verify the native-assets framework targets the device -------------------
# Apple LC_BUILD_VERSION platform: 2 = iOS (device), 7 = iOS Simulator.
IPA="$(ls build/ios/ipa/*.ipa 2>/dev/null | head -1 || true)"
if [ -z "$IPA" ]; then
  echo "✗ No IPA produced."
  exit 1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
unzip -q "$IPA" -d "$WORK"
FW="$WORK/Payload/Runner.app/Frameworks/objective_c.framework/objective_c"

if [ -f "$FW" ]; then
  PLATFORM="$(otool -l "$FW" | awk '/LC_BUILD_VERSION/{f=1} f&&/platform/{print $2; exit}')"
  case "$PLATFORM" in
    2) echo "✓ objective_c.framework: iOS device (platform 2)";;
    7) echo "✗ objective_c.framework is a SIMULATOR build (platform 7)."
       echo "  Do NOT upload. Re-run this script (the clean should fix it)."
       exit 1;;
    *) echo "⚠ objective_c.framework platform is '$PLATFORM' (expected 2). Inspect before uploading.";;
  esac
else
  echo "• objective_c.framework not embedded (statically linked) — nothing to verify."
fi

# --- Sentry symbols ----------------------------------------------------------
if [ -n "${SENTRY_AUTH_TOKEN:-}" ]; then
  echo "▸ Uploading debug symbols to Sentry…"
  dart run sentry_dart_plugin
  # The plugin uploads the Dart symbols only. The iOS dSYMs (app + every
  # framework) are what make a *native* crash readable, so upload those too,
  # with the sentry-cli the plugin just downloaded.
  CLI=".dart_tool/pub/bin/sentry_dart_plugin/sentry-cli"
  DSYMS="build/ios/archive/Runner.xcarchive/dSYMs"
  if [ -x "$CLI" ] && [ -d "$DSYMS" ]; then
    "$CLI" debug-files upload --org edulinky01 --project edulinky-mobile "$DSYMS"
  else
    echo "⚠ Could not upload dSYMs (missing $CLI or $DSYMS)."
  fi
fi

echo
echo "✓ IPA ready: $IPA"
echo "  Upload with Transporter, or:"
echo "  xcrun altool --upload-app --type ios -f \"$IPA\" --apiKey <KEY> --apiIssuer <ISSUER>"
