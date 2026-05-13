import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBar: StatusBarController!
    var hotkey: GlobalHotKey?
    let recorder = Recorder()
    let transcriber = Transcriber()
    let modeStore = ModeStore()
    var isRecording = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBar = StatusBarController(
            modes: modeStore.modes,
            activeMode: modeStore.activeMode,
            asrModel: Transcriber.modelDisplayName,
            llmModel: ModeStore.llmModel,
            onToggle: { [weak self] in self?.toggleRecording() },
            onSelectMode: { [weak self] name in
                guard let self else { return }
                self.modeStore.setActive(name)
                self.statusBar.setActiveMode(name)
            },
            onEditModes: { [weak self] in self?.modeStore.openModesFile() },
            onReloadModes: { [weak self] in
                guard let self else { return }
                self.modeStore.reload()
                self.statusBar.rebuildModesMenu(self.modeStore.modes, active: self.modeStore.activeMode)
            },
            onOpenLog: { Log.openLog() },
            onQuit: { NSApp.terminate(nil) }
        )

        Log.info("starting voice-to-text-mac")

        // Load model in background. Toggle is blocked until ready.
        Task.detached(priority: .userInitiated) { [weak self] in
            await self?.transcriber.load()
            await MainActor.run {
                self?.statusBar.setIcon(.idle)
            }
        }

        // Global hotkey: Ctrl+Space (toggle).
        hotkey = GlobalHotKey(keyCode: 49, modifierFlags: [.control]) { [weak self] in
            Task { @MainActor in self?.toggleRecording() }
        }
        if hotkey == nil {
            Log.info("global hotkey registration failed (check Accessibility / hotkey conflict)")
        }
    }

    func toggleRecording() {
        if !isRecording {
            guard transcriber.isLoaded else {
                Log.info("ASR model still loading; ignoring toggle")
                return
            }
            do {
                try recorder.start()
                isRecording = true
                statusBar.setIcon(.recording)
                statusBar.setRecordTitle(running: true)
            } catch {
                Log.info("recorder.start failed: \(error)")
                statusBar.setIcon(.error)
            }
            return
        }
        isRecording = false
        statusBar.setRecordTitle(running: false)
        guard let url = recorder.stop() else {
            statusBar.setIcon(.idle)
            return
        }
        statusBar.setIcon(.transcribing)
        let mode = modeStore.activeMode
        let modeCfg = modeStore.modes[mode]
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            let raw = await self.transcriber.transcribe(url: url)
            try? FileManager.default.removeItem(at: url)
            guard var text = raw, !text.isEmpty else {
                Log.info("empty transcription")
                await MainActor.run { self.statusBar.setIcon(.idle) }
                return
            }
            Log.info("raw: \(text)")

            if let cfg = modeCfg, cfg.useLLM, !cfg.prompt.isEmpty {
                await MainActor.run { self.statusBar.setIcon(.rewriting) }
                let prompt = cfg.prompt.replacingOccurrences(of: "{text}", with: text)
                if let rewritten = await Ollama.generate(prompt: prompt, model: ModeStore.llmModel), !rewritten.isEmpty {
                    text = rewritten
                    Log.info("rewritten (\(mode)): \(text)")
                } else {
                    Log.info("LLM rewrite empty or failed; keeping raw")
                }
            }

            Pasteboard.copy(text)
            Log.info("copied to clipboard (\(text.count) chars)")
            await MainActor.run {
                self.statusBar.setIcon(.idle)
                Notify.show(title: "Copied (\(mode))", body: String(text.prefix(200)))
            }
        }
    }
}
