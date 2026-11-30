#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="$ROOT/build/MiniMenuHider.app"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This must be built on a Mac (with Apple Command Line Tools)." >&2
  exit 1
fi

if ! command -v xcrun >/dev/null 2>&1 || ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Swift compiler not found. Run: xcode-select --install" >&2
  exit 1
fi

mkdir -p "$APP/Contents/MacOS"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
xcrun swiftc -O -swift-version 5 -framework AppKit -framework Carbon \
  "$ROOT/Sources/main.swift" -o "$APP/Contents/MacOS/MiniMenuHider"
chmod 755 "$APP/Contents/MacOS/MiniMenuHider"
codesign --force --sign - "$APP"

echo "Built: $APP"
