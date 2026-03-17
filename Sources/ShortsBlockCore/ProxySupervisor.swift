import Foundation

public final class ProxySupervisor {
    private var process: Process?
    private let logger: Logger

    public init(logger: Logger) {
        self.logger = logger
    }

    public func ensureRunning(config: RuntimeConfig) throws {
        if let process, process.isRunning {
            return
        }

        let stdoutURL = URL(fileURLWithPath: config.logPath)
        try FileManager.default.createDirectory(
            at: stdoutURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        if !FileManager.default.fileExists(atPath: config.logPath) {
            FileManager.default.createFile(atPath: config.logPath, contents: nil)
        }

        let stdoutHandle = try FileHandle(forWritingTo: stdoutURL)
        let stderrHandle = try FileHandle(forWritingTo: stdoutURL)
        try stdoutHandle.seekToEnd()
        try stderrHandle.seekToEnd()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: config.mitmdumpPath)
        process.arguments = [
            "--listen-host", config.proxyHost,
            "--listen-port", "\(config.proxyPort)",
            "--set", "confdir=\(config.mitmConfigurationDirectory)",
            "-s", config.addonScriptPath,
        ]
        process.standardOutput = stdoutHandle
        process.standardError = stderrHandle

        try process.run()
        self.process = process
        logger.log("Started mitmdump on \(config.proxyHost):\(config.proxyPort)")
    }

    public func stop() {
        guard let process else {
            return
        }

        if process.isRunning {
            process.terminate()
            process.waitUntilExit()
        }

        self.process = nil
        logger.log("Stopped mitmdump")
    }
}
