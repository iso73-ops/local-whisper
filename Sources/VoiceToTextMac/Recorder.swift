import AVFoundation
import Foundation

enum RecorderError: Error {
    case engineFailed
    case writeFailed
}

final class Recorder {
    private let engine = AVAudioEngine()
    private var file: AVAudioFile?
    private(set) var currentURL: URL?
    private var isRunning = false

    func start() throws {
        guard !isRunning else { return }

        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("vtt-\(UUID().uuidString).wav")
        let input = engine.inputNode
        let hwFormat = input.outputFormat(forBus: 0)
        guard let writeFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: hwFormat.sampleRate,
            channels: 1,
            interleaved: true
        ) else {
            throw RecorderError.engineFailed
        }

        let file = try AVAudioFile(forWriting: tmp, settings: writeFormat.settings)
        self.file = file
        self.currentURL = tmp

        input.installTap(onBus: 0, bufferSize: 4096, format: hwFormat) { [weak self] buffer, _ in
            guard let self, let file = self.file else { return }
            do {
                if hwFormat.channelCount == 1 && hwFormat.commonFormat == .pcmFormatInt16 {
                    try file.write(from: buffer)
                    return
                }
                // Mix-down to mono Int16 via AVAudioConverter.
                guard let converter = AVAudioConverter(from: hwFormat, to: writeFormat) else { return }
                let outFrames = AVAudioFrameCount(Double(buffer.frameLength) * writeFormat.sampleRate / hwFormat.sampleRate)
                guard let outBuf = AVAudioPCMBuffer(pcmFormat: writeFormat, frameCapacity: max(outFrames, 1)) else { return }
                var err: NSError?
                var supplied = false
                converter.convert(to: outBuf, error: &err) { _, status in
                    if supplied {
                        status.pointee = .endOfStream
                        return nil
                    }
                    supplied = true
                    status.pointee = .haveData
                    return buffer
                }
                if err == nil, outBuf.frameLength > 0 {
                    try file.write(from: outBuf)
                }
            } catch {
                Log.info("audio write error: \(error)")
            }
        }

        engine.prepare()
        try engine.start()
        isRunning = true
        Log.info("recording started")
    }

    func stop() -> URL? {
        guard isRunning else { return nil }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
        let url = currentURL
        file = nil
        currentURL = nil
        if let u = url {
            let dur = (try? AVAudioFile(forReading: u))?.length ?? 0
            Log.info("recording stopped: ~\(dur) frames at file \(u.lastPathComponent)")
        }
        return url
    }
}
