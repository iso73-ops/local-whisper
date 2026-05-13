import AppKit
import Foundation
import UserNotifications

enum Log {
    static let path: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("voice-to-text-mac", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("app.log")
    }()

    static func info(_ msg: String) {
        let ts = ISO8601DateFormatter().string(from: Date())
        let line = "[\(ts)] \(msg)\n"
        print(line, terminator: "")
        if let handle = try? FileHandle(forWritingTo: path) {
            try? handle.seekToEnd()
            handle.write(Data(line.utf8))
            try? handle.close()
        } else {
            try? line.data(using: .utf8)?.write(to: path)
        }
    }

    @MainActor
    static func openLog() {
        NSWorkspace.shared.open(path)
    }
}

enum Pasteboard {
    static func copy(_ s: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(s, forType: .string)
    }
}

@MainActor
enum Notify {
    static var didRequest = false

    static func show(title: String, body: String) {
        let center = UNUserNotificationCenter.current()
        if !didRequest {
            didRequest = true
            center.requestAuthorization(options: [.alert]) { _, _ in }
        }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        center.add(req, withCompletionHandler: nil)
    }
}
