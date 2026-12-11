#!/usr/bin/env bash
set -euo pipefail

APP_PATH="${1:-/Applications/TwoFA.app}"
PLIST_PATH="$HOME/Library/LaunchAgents/com.elliotreich.twofa.plist"
if [[ ! -x "$APP_PATH/Contents/MacOS/twofa" ]]; then
  echo "TwoFA.app was not found at $APP_PATH" >&2
  exit 1
fi

mkdir -p "$(dirname "$PLIST_PATH")"
cat > "$PLIST_PATH" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.elliotreich.twofa</string>
  <key>ProgramArguments</key><array><string>$APP_PATH/Contents/MacOS/twofa</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$HOME/Library/Logs/TwoFA.log</string>
  <key>StandardErrorPath</key><string>$HOME/Library/Logs/TwoFA.log</string>
</dict>
</plist>
PLIST
launchctl bootout "gui/$UID" "$PLIST_PATH" 2>/dev/null || true
launchctl bootstrap "gui/$UID" "$PLIST_PATH"
echo "TwoFA will launch at login. To disable it, run: launchctl bootout gui/$UID '$PLIST_PATH' && rm '$PLIST_PATH'"
