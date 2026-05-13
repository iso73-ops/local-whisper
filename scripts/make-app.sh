#!/bin/bash
set -e
cd "$(dirname "$0")/.."

swift build -c release

APP="./VoiceToTextMac.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/VoiceToTextMac "$APP/Contents/MacOS/"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>VoiceToTextMac</string>
  <key>CFBundleDisplayName</key><string>Voice to Text</string>
  <key>CFBundleIdentifier</key><string>local.voicetotextmac</string>
  <key>CFBundleVersion</key><string>1.0</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleExecutable</key><string>VoiceToTextMac</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>Needed to transcribe your voice.</string>
  <key>NSAppleEventsUsageDescription</key><string>Used to deliver transcribed text.</string>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP" 2>/dev/null || true

echo "Built $APP"
