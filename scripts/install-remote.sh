#!/bin/bash
# Remote one-liner installer:
#   curl -fsSL https://github.com/iso73-ops/local-whisper/releases/latest/download/install-remote.sh | bash
set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

say()  { echo -e "${GREEN}==>${NC} $1"; }
warn() { echo -e "${YELLOW}!!${NC} $1"; }
fail() { echo -e "${RED}xx${NC} $1"; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "macOS only"
[ "$(uname -m)" = "arm64" ]  || fail "Apple Silicon (M1/M2/M3/M4) only"

# --- brew ---
if ! command -v brew >/dev/null 2>&1; then
  say "installing Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# --- ollama ---
if ! command -v ollama >/dev/null 2>&1; then
  say "installing ollama"
  brew install ollama
fi
say "starting ollama service"
brew services start ollama >/dev/null 2>&1 || true
sleep 2
if ! ollama list 2>/dev/null | grep -q "llama3.2:3b"; then
  say "pulling llama3.2:3b (~2GB)"
  ollama pull llama3.2:3b
fi

# --- download app ---
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ZIP_URL="https://github.com/iso73-ops/local-whisper/releases/latest/download/VoiceToTextMac.zip"
say "downloading app: $ZIP_URL"
curl -fsSL -o "$TMP/app.zip" "$ZIP_URL" || fail "download failed"

say "unpacking"
unzip -q "$TMP/app.zip" -d "$TMP"

DEST="/Applications/VoiceToTextMac.app"
[ -d "$DEST" ] && { warn "removing old $DEST"; rm -rf "$DEST"; }
cp -R "$TMP/VoiceToTextMac.app" "$DEST"

say "removing quarantine"
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

say "ad-hoc codesigning"
codesign --force --deep --sign - "$DEST" >/dev/null 2>&1 || warn "codesign failed (non-fatal)"

say "launching"
open "$DEST"

cat <<EOF

${GREEN}Done.${NC}

Icon 🎙 in menubar. First launch downloads Whisper-large-v3-turbo (~1GB, 2-3 min).

Permissions on first record:
  - Microphone (popup → Allow)
  - System Settings → Privacy & Security → Accessibility → enable VoiceToTextMac

Hotkey: Ctrl+Space toggle. Output to clipboard.

Logs: ~/voice-to-text-mac/app.log
EOF
