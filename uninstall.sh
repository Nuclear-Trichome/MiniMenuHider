#!/bin/bash
set -euo pipefail

LABEL="local.minimenuhider"
DOMAIN="gui/$(id -u)"
DEST="$HOME/Applications/MiniMenuHider.app"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
  launchctl bootout "$DOMAIN/$LABEL"
fi
rm -f "$PLIST"
rm -rf "$DEST"
defaults delete "$LABEL" >/dev/null 2>&1 || true

echo "MiniMenuHider uninstalled; AlDente was not modified."
