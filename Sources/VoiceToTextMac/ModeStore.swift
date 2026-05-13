import AppKit
import Foundation

struct Mode: Codable {
    let useLLM: Bool
    let prompt: String

    enum CodingKeys: String, CodingKey {
        case useLLM = "llm"
        case prompt
    }
}

@MainActor
final class ModeStore {
    static let llmModel = ProcessInfo.processInfo.environment["VTT_LLM"] ?? "llama3.2:3b"

    private(set) var modes: [String: Mode] = [:]
    private(set) var activeMode: String = "Raw"

    var appDir: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("voice-to-text-mac", isDirectory: true)
    }
    var modesPath: URL { appDir.appendingPathComponent("modes.json") }
    var statePath: URL { appDir.appendingPathComponent("state.json") }

    init() {
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        reload()
        loadState()
        if modes[activeMode] == nil {
            activeMode = modes.keys.sorted().first ?? "Raw"
        }
    }

    func reload() {
        if !FileManager.default.fileExists(atPath: modesPath.path) {
            writeDefaults()
        }
        do {
            let data = try Data(contentsOf: modesPath)
            modes = try JSONDecoder().decode([String: Mode].self, from: data)
            if modes.isEmpty {
                writeDefaults()
                modes = defaultModes()
            }
        } catch {
            Log.info("modes.json invalid; restoring defaults: \(error)")
            modes = defaultModes()
            writeDefaults()
        }
    }

    func setActive(_ name: String) {
        guard modes[name] != nil else { return }
        activeMode = name
        saveState()
        Log.info("mode: \(name)")
    }

    func openModesFile() {
        NSWorkspace.shared.open(modesPath)
    }

    private func loadState() {
        guard let data = try? Data(contentsOf: statePath),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let m = obj["mode"] as? String else { return }
        activeMode = m
    }

    private func saveState() {
        let obj: [String: Any] = ["mode": activeMode]
        if let data = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted]) {
            try? data.write(to: statePath)
        }
    }

    private func writeDefaults() {
        let data = try? JSONEncoder().encode(defaultModes())
        try? data?.write(to: modesPath)
    }

    private func defaultModes() -> [String: Mode] {
        [
            "Raw": Mode(useLLM: false, prompt: ""),
            "Email": Mode(
                useLLM: true,
                prompt: """
                You are a writing assistant. Rewrite the following dictated text as a polished, professional email body. Preserve the original language. Fix grammar, punctuation, and structure. Do not add greetings or signatures unless the user dictated them. Output only the rewritten text with no commentary or quotes.

                Text:
                {text}
                """
            ),
            "Code": Mode(
                useLLM: true,
                prompt: """
                The user dictated a technical note or code description. Clean it up: fix programming terminology (e.g. 'use state' → 'useState', 'react query' → 'React Query'), fix punctuation, keep code identifiers verbatim, keep the original language. Output only the cleaned text with no commentary or quotes.

                Text:
                {text}
                """
            ),
            "Chat": Mode(
                useLLM: true,
                prompt: """
                Clean up this dictated text for a casual chat/Telegram message. Fix punctuation and obvious mis-recognitions but keep the tone casual and the original language. Output only the cleaned text with no commentary or quotes.

                Text:
                {text}
                """
            )
        ]
    }
}
