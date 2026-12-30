#!/usr/bin/env bash
set -euo pipefail

# Strictly verifies all 4 built Daylog release APKs before publishing a GitHub Release:
#   1. Requires BOTH aapt2 and apksigner to be present and executable (fails fast if missing)
#   2. Requires ALL 4 APKs (arm64-v8a, armeabi-v7a, x86_64, universal) to exist
#   3. Verifies versionName & ABI-specific versionCode match pubspec.yaml
#   4. Enforces STRICT zero android.permission.INTERNET declaration
#   5. Verifies APK signature & official release certificate SHA-256 fingerprint
#   6. Prints a ready-to-paste Markdown SHA-256 checksum table

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APK_DIR="${1:-$ROOT_DIR/build/app/outputs/flutter-apk}"
EXPECTED_CERT_SHA256="0a6257a0a0381b150e848353bdc3fd534c636304036d190bad98fe3737d9f1db"

ANDROID_SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
BUILD_TOOLS_DIR="$(ls -d "$ANDROID_SDK"/build-tools/* 2>/dev/null | sort -V | tail -n 1 || true)"
APKSIGNER="${APKSIGNER:-$(command -v apksigner || echo "$BUILD_TOOLS_DIR/apksigner")}"
AAPT2="${AAPT2:-$(command -v aapt2 || echo "$BUILD_TOOLS_DIR/aapt2")}"

if [[ -z "$AAPT2" || ! -x "$AAPT2" ]]; then
  echo "❌ REQUIRED TOOL MISSING: aapt2 not found or not executable (${AAPT2:-unset})."
  echo "   Install Android SDK build-tools or export AAPT2=/path/to/aapt2."
  exit 1
fi

if [[ -z "$APKSIGNER" || ! -x "$APKSIGNER" ]]; then
  echo "❌ REQUIRED TOOL MISSING: apksigner not found or not executable (${APKSIGNER:-unset})."
  echo "   Install Android SDK build-tools or export APKSIGNER=/path/to/apksigner."
  exit 1
fi

PUBSPEC_VERSION="$(grep -E '^version:' "$ROOT_DIR/pubspec.yaml" | head -n 1 | awk '{print $2}')"
EXPECTED_VER_NAME="${PUBSPEC_VERSION%%+*}"
EXPECTED_VER_CODE="${PUBSPEC_VERSION##*+}"

APKS=(
  "app-arm64-v8a-release.apk|daylog-v${EXPECTED_VER_NAME}-arm64-v8a.apk|$((2000 + EXPECTED_VER_CODE))"
  "app-armeabi-v7a-release.apk|daylog-v${EXPECTED_VER_NAME}-armeabi-v7a.apk|$((1000 + EXPECTED_VER_CODE))"
  "app-x86_64-release.apk|daylog-v${EXPECTED_VER_NAME}-x86_64.apk|$((4000 + EXPECTED_VER_CODE))"
  "app-release.apk|daylog-v${EXPECTED_VER_NAME}-universal.apk|${EXPECTED_VER_CODE}"
)

echo "=== Daylog Strict Release APK Verification (expected v${EXPECTED_VER_NAME}+${EXPECTED_VER_CODE}) ==="
echo "APK directory : $APK_DIR"
echo "aapt2         : $AAPT2"
echo "apksigner     : $APKSIGNER"
echo

FOUND=0
FAILED=0
declare -a SUMMARY_ROWS=()

for entry in "${APKS[@]}"; do
  IFS='|' read -r SRC_NAME REL_NAME EXPECTED_APK_CODE <<< "$entry"
  APK_PATH="$APK_DIR/$SRC_NAME"

  echo "▶ Checking $SRC_NAME ($REL_NAME)"

  if [[ ! -f "$APK_PATH" ]]; then
    echo "  ❌ MISSING REQUIRED APK: $APK_PATH"
    FAILED=1
    echo
    continue
  fi
  FOUND=$((FOUND + 1))

  BADGING="$("$AAPT2" dump badging "$APK_PATH")"
  ACTUAL_VER_NAME="$(echo "$BADGING" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p" | head -n 1)"
  ACTUAL_VER_CODE="$(echo "$BADGING" | sed -n "s/.*versionCode='\([^']*\)'.*/\1/p" | head -n 1)"
  if [[ "$ACTUAL_VER_NAME" != "$EXPECTED_VER_NAME" || "$ACTUAL_VER_CODE" != "$EXPECTED_APK_CODE" ]]; then
    echo "  ❌ Version mismatch: APK has ${ACTUAL_VER_NAME}+${ACTUAL_VER_CODE}, expected ${EXPECTED_VER_NAME}+${EXPECTED_APK_CODE}"
    FAILED=1
  else
    echo "  ✅ Version matches: v${ACTUAL_VER_NAME}+${ACTUAL_VER_CODE}"
  fi

  PERMS="$("$AAPT2" dump permissions "$APK_PATH")"
  if echo "$PERMS" | grep -q "android.permission.INTERNET"; then
    echo "  ❌ PRIVACY VIOLATION: APK declares android.permission.INTERNET!"
    FAILED=1
  else
    echo "  ✅ Zero INTERNET permission confirmed"
  fi

  CERT_OUT="$("$APKSIGNER" verify --print-certs "$APK_PATH" 2>&1)" || {
    echo "  ❌ APK signature verification failed!"
    echo "$CERT_OUT"
    FAILED=1
    echo
    continue
  }
  ACTUAL_CERT="$(echo "$CERT_OUT" | grep -i "certificate SHA-256 digest:" | head -n 1 | awk '{print tolower($NF)}')"
  if [[ "$ACTUAL_CERT" != "$EXPECTED_CERT_SHA256" ]]; then
    echo "  ❌ Signing certificate mismatch! Got: ${ACTUAL_CERT:-none}"
    FAILED=1
  else
    echo "  ✅ Official release certificate verified ($ACTUAL_CERT)"
  fi

  SHA256="$(sha256sum "$APK_PATH" | awk '{print $1}')"
  SIZE_MB="$(awk -v b="$(stat -c%s "$APK_PATH")" 'BEGIN { printf "%.1f MB", b / 1048576 }')"
  echo "  ✅ SHA-256: $SHA256 ($SIZE_MB)"
  SUMMARY_ROWS+=("| \`$REL_NAME\` | $SIZE_MB | \`$SHA256\` |")
  echo
done

if [[ "$FOUND" -ne "${#APKS[@]}" ]]; then
  echo "❌ Expected all ${#APKS[@]} release APKs, found only $FOUND."
  FAILED=1
fi

if [[ "$FAILED" -ne 0 ]]; then
  echo "❌ Release verification FAILED!"
  exit 1
fi

echo "=== Release Checksums (Markdown) ==="
echo "| File | Size | SHA-256 |"
echo "| --- | --- | --- |"
for row in "${SUMMARY_ROWS[@]}"; do
  echo "$row"
done
echo
echo "✅ All $FOUND/${#APKS[@]} required release APKs passed every strict check."
