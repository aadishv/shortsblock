import Foundation

public final class Logger {
    private let logPath: String
    private let lock = NSLock()

    public init(logPath: String) {
        self.logPath = logPath
    }

    public func log(_ message: String) {
        lock.lock()
        defer { lock.unlock() }

        let timestamp = ISO8601DateFormatter().string(from: Date())
        let line = "[\(timestamp)] \(message)\n"
        let url = URL(fileURLWithPath: logPath)

        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            if !FileManager.default.fileExists(atPath: logPath) {
                FileManager.default.createFile(atPath: logPath, contents: nil)
            }

            let handle = try FileHandle(forWritingTo: url)
            defer { try? handle.close() }
            try handle.seekToEnd()

            if let data = line.data(using: .utf8) {
                try handle.write(contentsOf: data)
            }
        } catch {
            fputs("shortsblock logger error: \(error)\n", stderr)
        }
    }
}
