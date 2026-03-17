import Foundation
import ShortsBlockCore

@main
struct ShortsBlockCLI {
    static func main() {
        do {
            try run()
        } catch {
            fputs("shortsblock: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    private static func run() throws {
        let arguments = Array(CommandLine.arguments.dropFirst())

        guard let command = arguments.first else {
            printUsage()
            return
        }

        switch command {
        case "install":
            let repositoryRoot = optionValue("--repository-root", in: arguments) ?? FileManager.default.currentDirectoryPath
            try Installer.install(repositoryRoot: repositoryRoot, executablePath: CommandLine.arguments[0])
            print("Installed shortsblock into \(AppPaths.installRoot)")
        case "start":
            try start(arguments: Array(arguments.dropFirst()))
        case "status":
            try status()
        case "cleanup":
            try cleanup()
        case "uninstall":
            try Installer.uninstall()
            print("Uninstalled shortsblock")
        case "help", "--help", "-h":
            printUsage()
        default:
            throw NSError(
                domain: "ShortsBlock",
                code: 8,
                userInfo: [NSLocalizedDescriptionKey: "Unknown command \(command)"]
            )
        }
    }

    private static func start(arguments: [String]) throws {
        try Privileges.requireRoot()
        let config = try requireConfig()
        var state = try JSONStore.loadIfPresent(BlockState.self, from: AppPaths.stateFile) ?? BlockState()
        let requestedDeadline = try DateParsing.parseDeadline(from: arguments)

        if let existingDeadline = state.lockedUntil, state.isBlocking(), requestedDeadline <= existingDeadline {
            throw NSError(
                domain: "ShortsBlock",
                code: 9,
                userInfo: [NSLocalizedDescriptionKey: "Block already active until \(DateParsing.render(existingDeadline)). Use a later deadline if you want to extend it."]
            )
        }

        if !state.certificateInstalled || !FileManager.default.fileExists(atPath: config.certificatePath) {
            let logger = Logger(logPath: config.logPath)
            try CertificateManager.installCertificate(config: config, logger: logger)
            state.certificateInstalled = true
        }

        let wasBlocking = state.isBlocking()
        if !wasBlocking {
            state.previousProxySnapshot = try ProxyManager.captureSystemProxy(for: config.networkServices)
        }
        state.active = true
        state.startedAt = wasBlocking ? state.startedAt : Date()
        state.lockedUntil = max(state.lockedUntil ?? .distantPast, requestedDeadline)
        state.updatedAt = Date()

        try JSONStore.save(state, to: AppPaths.stateFile)
        try Launchd.kickstart(config: config)
        print("Blocking YouTube Shorts until \(DateParsing.render(state.lockedUntil))")
    }

    private static func cleanup() throws {
        try Privileges.requireRoot()
        let config = try requireConfig()
        var state = try JSONStore.loadIfPresent(BlockState.self, from: AppPaths.stateFile) ?? BlockState()

        if state.isBlocking() {
            throw NSError(
                domain: "ShortsBlock",
                code: 10,
                userInfo: [NSLocalizedDescriptionKey: "Block remains active until \(DateParsing.render(state.lockedUntil))."]
            )
        }

        state.active = false
        state.lockedUntil = nil
        state.startedAt = nil
        state.updatedAt = Date()
        try JSONStore.save(state, to: AppPaths.stateFile)

        let logger = Logger(logPath: config.logPath)
        try ProxyManager.restoreSystemProxy(state.previousProxySnapshot, logger: logger)
        state.previousProxySnapshot = []
        try JSONStore.save(state, to: AppPaths.stateFile)
        try PFManager.applyRules(PFManager.renderRules(for: config, isActive: false), config: config, logger: logger)
        try Launchd.kickstart(config: config)
        print("Cleared expired block state")
    }

    private static func status() throws {
        let config = try JSONStore.loadIfPresent(RuntimeConfig.self, from: AppPaths.configFile)
        let state = try JSONStore.loadIfPresent(BlockState.self, from: AppPaths.stateFile) ?? BlockState()

        if config == nil {
            print("shortsblock is not installed")
            return
        }

        let installed = FileManager.default.fileExists(atPath: AppPaths.installedDaemon)
        let active = state.isBlocking()

        print("installed: \(installed ? "yes" : "no")")
        print("active: \(active ? "yes" : "no")")
        print("locked until: \(DateParsing.render(state.lockedUntil))")
        print("certificate installed: \(state.certificateInstalled ? "yes" : "no")")

        if let config {
            print("proxy: \(config.proxyHost):\(config.proxyPort)")
            print("network services: \(config.networkServices.joined(separator: ", "))")
        }
    }

    private static func requireConfig() throws -> RuntimeConfig {
        guard let config = try JSONStore.loadIfPresent(RuntimeConfig.self, from: AppPaths.configFile) else {
            throw NSError(
                domain: "ShortsBlock",
                code: 11,
                userInfo: [NSLocalizedDescriptionKey: "shortsblock is not installed. Run install first."]
            )
        }

        return config
    }

    private static func optionValue(_ flag: String, in arguments: [String]) -> String? {
        guard let flagIndex = arguments.firstIndex(of: flag) else {
            return nil
        }

        let valueIndex = arguments.index(after: flagIndex)
        guard valueIndex < arguments.endIndex else {
            return nil
        }

        return arguments[valueIndex]
    }

    private static func printUsage() {
        print(
            """
            Usage:
              shortsblock install --repository-root /path/to/repo
              shortsblock start --until YYYY-MM-DD
              shortsblock start --days N
              shortsblock start --hours N
              shortsblock start --minutes N
              shortsblock status
              shortsblock cleanup
              shortsblock uninstall
            """
        )
    }
}
