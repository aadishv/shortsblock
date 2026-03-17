import Foundation

public enum CertificateManager {
    public static func ensureCertificateExists(config: RuntimeConfig, logger: Logger? = nil) throws {
        guard !FileManager.default.fileExists(atPath: config.certificatePath) else {
            return
        }

        logger?.log("Generating mitmproxy CA certificate")

        let process = Process()
        process.executableURL = URL(fileURLWithPath: config.mitmdumpPath)
        process.arguments = [
            "--listen-host", config.proxyHost,
            "--listen-port", "\(config.proxyPort)",
            "--set", "confdir=\(config.mitmConfigurationDirectory)",
            "-s", config.addonScriptPath,
        ]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        try FileManager.default.createDirectory(
            at: URL(fileURLWithPath: config.mitmConfigurationDirectory),
            withIntermediateDirectories: true
        )

        try process.run()
        defer {
            if process.isRunning {
                process.terminate()
                process.waitUntilExit()
            }
        }

        let deadline = Date().addingTimeInterval(10)

        while Date() < deadline {
            if FileManager.default.fileExists(atPath: config.certificatePath) {
                logger?.log("mitmproxy CA certificate generated at \(config.certificatePath)")
                return
            }

            Thread.sleep(forTimeInterval: 0.25)
        }

        throw NSError(
            domain: "ShortsBlock",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Timed out waiting for mitmproxy CA certificate at \(config.certificatePath)"]
        )
    }

    public static func installCertificate(config: RuntimeConfig, logger: Logger? = nil) throws {
        try ensureCertificateExists(config: config, logger: logger)
        try Shell.run(
            "/usr/bin/security",
            [
                "add-trusted-cert",
                "-d",
                "-r", "trustRoot",
                "-k", "/Library/Keychains/System.keychain",
                config.certificatePath,
            ],
            check: false
        )
        logger?.log("Installed mitmproxy CA certificate into System keychain")
    }
}
