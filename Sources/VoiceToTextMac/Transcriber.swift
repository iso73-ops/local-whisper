import Foundation
import WhisperKit

actor Transcriber {
    static let modelDisplayName = ProcessInfo.processInfo.environment["VTT_ASR_MODEL"] ?? "openai_whisper-large-v3_turbo"
    private var kit: WhisperKit?
    nonisolated(unsafe) private(set) var isLoaded = false

    func load() async {
        let name = Self.modelDisplayName
        Log.info("loading ASR model \(name) ...")
        do {
            let config = WhisperKitConfig(
                model: name,
                verbose: false,
                logLevel: .none,
                prewarm: true,
                load: true,
                download: true
            )
            kit = try await WhisperKit(config)
            isLoaded = true
            Log.info("ASR model loaded")
        } catch {
            Log.info("ASR model load failed: \(error)")
        }
    }

    func transcribe(url: URL) async -> String? {
        guard let kit else { return nil }
        do {
            let results = try await kit.transcribe(audioPath: url.path)
            let joined = results.map { $0.text }.joined(separator: " ")
            return joined.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            Log.info("transcribe failed: \(error)")
            return nil
        }
    }
}
