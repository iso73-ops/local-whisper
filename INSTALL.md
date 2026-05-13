# Voice to Text — установка (macOS, Apple Silicon)

Native menubar app. Hotkey **Ctrl+Space** → запись → второй раз → транскрипт в буфер.

## Требования

- macOS 14+, Apple Silicon (M1/M2/M3/M4)
- ~5 GB свободного места (Whisper модель ~1 GB + Ollama LLM ~2 GB)

## 1. Установить Ollama (для пост-обработки в режимах Email/Code/Chat)

```bash
brew install ollama
brew services start ollama
ollama pull llama3.2:3b
```

Если режим **Raw** устраивает — Ollama не нужен.

## 2. Установить приложение

Распакуй архив, перетащи `VoiceToTextMac.app` в `/Applications` (или куда угодно).

Снять карантин Gatekeeper (приложение неподписанное):

```bash
xattr -dr com.apple.quarantine /Applications/VoiceToTextMac.app
```

Иначе при первом запуске: правый клик → **Open** → подтвердить.

## 3. Запуск

Двойной клик по `VoiceToTextMac.app`. Иконка 🎙 в menubar.

Первый запуск качает Whisper-large-v3-turbo (~1 GB) — 2-3 минуты, иконка ⚠️ или 🎙 после загрузки.

## 4. Разрешения

macOS попросит при первой записи:

- **Микрофон** — Allow
- **Accessibility** — System Settings → Privacy & Security → Accessibility → включи `VoiceToTextMac` (для глобального хоткея)
- **Notifications** — для уведомления о копировании

## 5. Использование

- **Ctrl+Space** — toggle запись/стоп
- Или: клик иконки 🎙 → **● Start recording**
- После стопа — текст в clipboard, paste куда угодно через Cmd+V
- Mode (Raw / Email / Code / Chat) — клик иконки → **Mode** → выбрать

## Иконки

- 🎙 idle
- 🔴 запись
- ⏳ транскрипция
- 🤖 LLM rewrite
- ⚠️ ошибка (см. лог)

## Autostart

System Settings → General → Login Items → добавить `VoiceToTextMac.app`.

## Файлы

- Лог: `~/voice-to-text-mac/app.log`
- Modes: `~/voice-to-text-mac/modes.json` (Edit modes… в меню)
- State: `~/voice-to-text-mac/state.json`
