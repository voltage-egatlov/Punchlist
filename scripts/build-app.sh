#!/bin/zsh
# Builds Punchlist.app, installs it to ~/Applications, and (re)launches it.
set -euo pipefail
cd "${0:A:h}/.."

swift build -c release --product Punchlist

APP=build/Punchlist.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/Punchlist "$APP/Contents/MacOS/Punchlist"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Punchlist</string>
  <key>CFBundleDisplayName</key><string>Punchlist</string>
  <key>CFBundleIdentifier</key><string>com.tejchhabra.Punchlist</string>
  <key>CFBundleExecutable</key><string>Punchlist</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"

mkdir -p ~/Applications
pkill -x Punchlist 2>/dev/null || true
rm -rf ~/Applications/Punchlist.app
cp -R "$APP" ~/Applications/
open ~/Applications/Punchlist.app
echo "Installed ~/Applications/Punchlist.app"
