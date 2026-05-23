#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
APP_PATH="$PROJECT_DIR/dist/NudgeLocal.app"

if [[ ! -d "$APP_PATH" ]]; then
  echo "App not found; building first..."
  "$SCRIPT_DIR/build-local.sh"
fi

open "$APP_PATH"
echo "Opened $APP_PATH"
echo "Note: grant Accessibility permission manually in System Settings if prompted."
