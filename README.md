# local-whisper

Native macOS menubar voice-to-text app. Hold a hotkey, get transcript on the clipboard. All processing local — Whisper (CoreML) for ASR, Ollama for optional rewrite.

## Quick install

```bash
curl -fsSL https://github.com/iso73-ops/local-whisper/releases/latest/download/install-remote.sh | bash
```

What it does:
1. Verifies Apple Silicon
2. Installs Homebrew + Ollama if missing
3. Pulls `llama3.2:3b` (~2 GB, for Email/Code/Chat modes)
4. Downloads `VoiceToTextMac.app` from the latest release
5. Copies to `/Applications`, strips Gatekeeper quarantine, ad-hoc codesigns
6. Launches the app

Manual install: download `VoiceToTextMac-installer.zip` from [Releases](https://github.com/iso73-ops/local-whisper/releases), unzip, run `./install.sh`.

## Requirements

- macOS 14+, Apple Silicon (M1/M2/M3/M4)
- ~5 GB disk (Whisper ~1 GB + Ollama llama3.2:3b ~2 GB)

## Usage

- Menubar icon 🎙 → click **● Start recording**, or press **Ctrl+Space**
- Speak. Press again to stop.
- Text lands on the system clipboard. `Cmd+V` to paste anywhere.

### Modes

Submenu **Mode** in the menubar:

| Mode  | Behavior                                                  |
|-------|-----------------------------------------------------------|
| Raw   | Whisper transcript, no rewrite (no LLM call)              |
| Email | LLM polishes into professional email body                 |
| Code  | LLM fixes programming terminology, keeps identifiers      |
| Chat  | LLM cleans punctuation, keeps casual tone                 |

Prompts live in `~/voice-to-text-mac/modes.json` — edit and click **Reload modes**.

### Status icons

- 🎙 idle
- 🔴 recording
- ⏳ transcribing (Whisper)
- 🤖 rewriting (Ollama)
- ⚠️ error (check log)

## Permissions

First-run prompts:
- **Microphone** — Allow
- **Accessibility** — System Settings → Privacy & Security → Accessibility → enable `VoiceToTextMac` (required for Ctrl+Space global hotkey)
- **Notifications** — for "copied" confirmation

## Configuration

Env vars (set before launch):

| Var              | Default                            | Notes                                                 |
|------------------|------------------------------------|-------------------------------------------------------|
| `VTT_ASR_MODEL`  | `openai_whisper-large-v3_turbo`    | Any model in `argmaxinc/whisperkit-coreml` HF repo    |
| `VTT_LLM`        | `llama3.2:3b`                      | Any ollama model (must be `ollama pull`-ed)           |
| `OLLAMA_URL`     | `http://127.0.0.1:11434`           | Override if ollama runs elsewhere                     |

## Build from source

```bash
git clone https://github.com/iso73-ops/local-whisper.git
cd local-whisper
swift build -c release
./scripts/make-app.sh   # assembles VoiceToTextMac.app from the release binary
```

Requires Xcode 16+, Swift 6.

## Stack

- **ASR**: [WhisperKit](https://github.com/argmaxinc/WhisperKit) (CoreML Whisper, runs on ANE/GPU)
- **Audio**: `AVAudioEngine` → temp WAV
- **Hotkey**: Carbon HotKey API (global, no Accessibility *required* for hotkey registration; needed only for some macOS versions)
- **LLM**: `URLSession` → Ollama HTTP `/api/generate`
- **UI**: AppKit `NSStatusItem`, `NSMenu`, `UNUserNotificationCenter`

## Files

- Log: `~/voice-to-text-mac/app.log`
- Modes: `~/voice-to-text-mac/modes.json`
- State: `~/voice-to-text-mac/state.json`

## License

MIT
