#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
DERIVED_DATA="$PROJECT_DIR/.build/DerivedData"
DIST_DIR="$PROJECT_DIR/dist"
APP_NAME="NudgeLocal"

cd "$PROJECT_DIR"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: xcodebuild not found. Install Xcode command line tools." >&2
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    echo "xcodegen not found; installing via Homebrew..."
    brew install xcodegen
  else
    echo "error: xcodegen not found and Homebrew is unavailable." >&2
    exit 1
  fi
fi

echo "==> Generating Xcode project..."
xcodegen generate

echo "==> Building $APP_NAME (Release)..."
xcodebuild \
  -project "$PROJECT_DIR/Nudge.xcodeproj" \
  -scheme Nudge \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGN_IDENTITY="-" \
  DEVELOPMENT_TEAM="" \
  CODE_SIGN_STYLE=Manual \
  build

BUILT_APP="$DERIVED_DATA/Build/Products/Release/$APP_NAME.app"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "error: expected app not found at $BUILT_APP" >&2
  exit 1
fi

mkdir -p "$DIST_DIR"
rm -rf "$DIST_DIR/$APP_NAME.app"
cp -R "$BUILT_APP" "$DIST_DIR/$APP_NAME.app"

echo "Built app: $DIST_DIR/$APP_NAME.app"
