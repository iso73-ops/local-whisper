#!/bin/bash
set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

say()  { echo -e "${GREEN}==>${NC} $1"; }
warn() { echo -e "${YELLOW}!!${NC} $1"; }
fail() { echo -e "${RED}xx${NC} $1"; exit 1; }

# --- 1. preflight ---
[ "$(uname -s)" = "Darwin" ] || fail "macOS only"
[ "$(uname -m)" = "arm64" ]  || fail "Apple Silicon (M1/M2/M3/M4) only"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_SRC="$SCRIPT_DIR/VoiceToTextMac.app"
[ -d "$APP_SRC" ] || fail "VoiceToTextMac.app not found next to install.sh"

# --- 2. brew ---
if ! command -v brew >/dev/null 2>&1; then
  say "installing Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# --- 3. ollama (for Email/Code/Chat modes) ---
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

# --- 4. install app ---
DEST="/Applications/VoiceToTextMac.app"
if [ -d "$DEST" ]; then
  warn "removing old $DEST"
  rm -rf "$DEST"
fi
say "copying app to /Applications"
cp -R "$APP_SRC" "$DEST"

say "removing quarantine flag"
xattr -dr com.apple.quarantine "$DEST" 2>/dev/null || true

say "ad-hoc code signing"
codesign --force --deep --sign - "$DEST" >/dev/null 2>&1 || warn "codesign failed (non-fatal)"

# --- 5. launch ---
say "launching"
open "$DEST"

cat <<EOF

${GREEN}Done.${NC}

Icon 🎙 in menubar (top right). First launch downloads Whisper model (~1GB, 2-3 min).

Grant permissions on first record:
  - Microphone (popup → Allow)
  - System Settings → Privacy & Security → Accessibility → enable VoiceToTextMac (for Ctrl+Space hotkey)

Hotkey: Ctrl+Space toggle. Output goes to clipboard. Cmd+V to paste.

Logs:  ~/voice-to-text-mac/app.log
Modes: ~/voice-to-text-mac/modes.json
EOF
