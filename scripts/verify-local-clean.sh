#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
DERIVED_DATA="$PROJECT_DIR/.build/DerivedData"
APP_PATH="$PROJECT_DIR/dist/NudgeLocal.app"

cd "$PROJECT_DIR"

require_full_xcode() {
  local dev_path
  dev_path="$(xcode-select -p 2>/dev/null || true)"
  if [[ "$dev_path" != *"Xcode.app"* ]]; then
    echo "FAIL: Full Xcode is required. Install Xcode and run: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer" >&2
    exit 1
  fi
}

echo "==> Source privacy checks..."
fail=0
check_absent() {
  local label="$1"
  shift
  if rg -n "$@" Nudge 2>/dev/null; then
    echo "FAIL: $label still present in Nudge/" >&2
    fail=1
  else
    echo "OK: no $label in Nudge/"
  fi
}

check_absent "Analytics" 'Analytics|analytics\.plumbug|openpanel|clientId'
check_absent "URLSession/URLRequest" 'URLSession|URLRequest'
check_absent "external promo" 'ko-fi|Support Nudge|openSponsor'
check_absent "hardcoded https endpoints" 'https://' --glob '*.swift'

if rg -n 'NSWorkspace\.shared\.open' Nudge --glob '*.swift' | rg -v 'x-apple.systempreferences'; then
  echo "FAIL: unexpected external URL opens" >&2
  fail=1
else
  echo "OK: only operational System Settings URL opens"
fi

if [[ "$fail" -ne 0 ]]; then
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    echo "xcodegen not found; installing via Homebrew..."
    brew install xcodegen
  else
    echo "error: xcodegen required" >&2
    exit 1
  fi
fi

require_full_xcode

echo "==> xcodegen generate..."
xcodegen generate

echo "==> xcodebuild build..."
xcodebuild \
  -project "$PROJECT_DIR/Nudge.xcodeproj" \
  -scheme Nudge \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGN_IDENTITY="-" \
  DEVELOPMENT_TEAM="" \
  CODE_SIGN_STYLE=Manual \
  build

mkdir -p "$PROJECT_DIR/dist"
BUILT_APP="$DERIVED_DATA/Build/Products/Release/NudgeLocal.app"
rm -rf "$APP_PATH"
cp -R "$BUILT_APP" "$APP_PATH"

echo "==> xcodebuild test..."
xcodebuild \
  -project "$PROJECT_DIR/Nudge.xcodeproj" \
  -scheme Nudge \
  -configuration Debug \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGN_IDENTITY="-" \
  DEVELOPMENT_TEAM="" \
  CODE_SIGN_STYLE=Manual \
  test

echo "OK: tests passed"

echo "==> codesign inspection..."
codesign -dv --verbose=4 "$APP_PATH" 2>&1 | sed -n '1,12p'
echo "==> entitlements..."
codesign -d --entitlements - "$APP_PATH" 2>&1 | sed -n '1,20p'

echo "==> git diff --check..."
git diff --check

echo "verify-local-clean.sh finished"
