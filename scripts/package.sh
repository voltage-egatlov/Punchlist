#!/bin/zsh
# Builds a universal (Apple silicon + Intel) build/Punchlist.app. Usage: scripts/package.sh [version]
set -euo pipefail
cd "${0:A:h}/.."
VERSION="${1:-1.0}"

swift build -c release --product Punchlist --arch arm64 --arch x86_64

APP=build/Punchlist.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/apple/Products/Release/Punchlist "$APP/Contents/MacOS/Punchlist"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Punchlist</string>
  <key>CFBundleDisplayName</key><string>Punchlist</string>
  <key>CFBundleIdentifier</key><string>com.tejchhabra.Punchlist</string>
  <key>CFBundleExecutable</key><string>Punchlist</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"
echo "Built $APP ($VERSION)"
