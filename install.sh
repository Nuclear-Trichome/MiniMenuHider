#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LABEL="local.minimenuhider"
DOMAIN="gui/$(id -u)"
DEST="$HOME/Applications/MiniMenuHider.app"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

bash "$ROOT/build.sh"

if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
  launchctl bootout "$DOMAIN/$LABEL"
fi

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$DEST"
ditto "$ROOT/build/MiniMenuHider.app" "$DEST"

# Escape XML-sensitive characters in the per-user app path.
EXEC_PATH="$DEST/Contents/MacOS/MiniMenuHider"
XML_EXEC="$(printf '%s' "$EXEC_PATH" | sed -e 's/\&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g' -e "s/'/\&apos;/g")"
cat > "$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>Label</key><string>$LABEL</string>
    <key>ProgramArguments</key><array><string>$XML_EXEC</string></array>
    <key>RunAtLoad</key><true/>
    <key>ProcessType</key><string>Interactive</string>
</dict></plist>
PLIST_EOF

plutil -lint "$PLIST"
launchctl bootstrap "$DOMAIN" "$PLIST"

echo "Installed: $DEST"
echo "Login service: $LABEL"
echo "On first launch, find the | marker in the menu bar."
echo "Command-drag AlDente to its left, then press Control+Option+Command+H."
echo "Press the same shortcut again to reveal hidden items."
echo "To remove: bash \"$ROOT/uninstall.sh\""
