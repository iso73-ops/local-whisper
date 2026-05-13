import Foundation

enum Ollama {
    static let baseURL: URL = URL(string: ProcessInfo.processInfo.environment["OLLAMA_URL"] ?? "http://127.0.0.1:11434")!

    static func generate(prompt: String, model: String) async -> String? {
        let url = baseURL.appendingPathComponent("/api/generate")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["model": model, "prompt": prompt, "stream": false]
        do {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            Log.info("ollama: body encode failed: \(error)")
            return nil
        }

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
            let resp = (obj["response"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return resp
        } catch {
            Log.info("ollama request failed: \(error)")
            return nil
        }
    }
}
