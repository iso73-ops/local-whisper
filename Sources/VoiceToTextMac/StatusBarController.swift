import AppKit

enum StatusIcon: String {
    case idle = "🎙"
    case recording = "🔴"
    case transcribing = "⏳"
    case rewriting = "🤖"
    case error = "⚠️"
}

@MainActor
final class StatusBarController {
    private let item: NSStatusItem
    private let recordItem = NSMenuItem(title: "● Start recording", action: #selector(onRecord), keyEquivalent: "")
    private let modesMenuItem = NSMenuItem(title: "Mode", action: nil, keyEquivalent: "")
    private let modesSubmenu = NSMenu()
    private let onToggle: () -> Void
    private let onSelectMode: (String) -> Void
    private let onEditModes: () -> Void
    private let onReloadModes: () -> Void
    private let onOpenLog: () -> Void
    private let onQuit: () -> Void
    private var modes: [String: Mode]
    private var activeMode: String

    init(
        modes: [String: Mode],
        activeMode: String,
        asrModel: String,
        llmModel: String,
        onToggle: @escaping () -> Void,
        onSelectMode: @escaping (String) -> Void,
        onEditModes: @escaping () -> Void,
        onReloadModes: @escaping () -> Void,
        onOpenLog: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.modes = modes
        self.activeMode = activeMode
        self.onToggle = onToggle
        self.onSelectMode = onSelectMode
        self.onEditModes = onEditModes
        self.onReloadModes = onReloadModes
        self.onOpenLog = onOpenLog
        self.onQuit = onQuit
        self.item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.item.button?.title = StatusIcon.idle.rawValue

        let menu = NSMenu()
        recordItem.target = self
        menu.addItem(recordItem)
        menu.addItem(.separator())

        modesMenuItem.submenu = modesSubmenu
        rebuildModesMenu(modes, active: activeMode)
        menu.addItem(modesMenuItem)

        let hotkeyInfo = NSMenuItem(title: "Hotkey: Ctrl+Space (toggle)", action: nil, keyEquivalent: "")
        hotkeyInfo.isEnabled = false
        menu.addItem(hotkeyInfo)

        let asrInfo = NSMenuItem(title: "ASR: \(asrModel)", action: nil, keyEquivalent: "")
        asrInfo.isEnabled = false
        menu.addItem(asrInfo)

        let llmInfo = NSMenuItem(title: "LLM: \(llmModel)", action: nil, keyEquivalent: "")
        llmInfo.isEnabled = false
        menu.addItem(llmInfo)

        menu.addItem(.separator())

        let editItem = NSMenuItem(title: "Edit modes…", action: #selector(onEdit), keyEquivalent: "")
        editItem.target = self
        menu.addItem(editItem)

        let reloadItem = NSMenuItem(title: "Reload modes", action: #selector(onReload), keyEquivalent: "")
        reloadItem.target = self
        menu.addItem(reloadItem)

        let logItem = NSMenuItem(title: "Open log", action: #selector(onLog), keyEquivalent: "")
        logItem.target = self
        menu.addItem(logItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(onQuitClick), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        self.item.menu = menu
    }

    func rebuildModesMenu(_ modes: [String: Mode], active: String) {
        self.modes = modes
        self.activeMode = active
        modesSubmenu.removeAllItems()
        for name in modes.keys.sorted() {
            let it = NSMenuItem(title: name, action: #selector(onModePick(_:)), keyEquivalent: "")
            it.target = self
            it.state = (name == active) ? .on : .off
            modesSubmenu.addItem(it)
        }
    }

    func setActiveMode(_ name: String) {
        activeMode = name
        for it in modesSubmenu.items {
            it.state = (it.title == name) ? .on : .off
        }
    }

    func setIcon(_ icon: StatusIcon) {
        item.button?.title = icon.rawValue
    }

    func setRecordTitle(running: Bool) {
        recordItem.title = running ? "■ Stop recording" : "● Start recording"
    }

    @objc private func onRecord() { onToggle() }
    @objc private func onEdit() { onEditModes() }
    @objc private func onReload() { onReloadModes() }
    @objc private func onLog() { onOpenLog() }
    @objc private func onQuitClick() { onQuit() }

    @objc private func onModePick(_ sender: NSMenuItem) {
        onSelectMode(sender.title)
    }
}
