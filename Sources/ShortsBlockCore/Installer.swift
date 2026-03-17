import Foundation

public enum Installer {
    public static func install(repositoryRoot: String, executablePath: String) throws {
        try Privileges.requireRoot()

        let logger = Logger(logPath: AppPaths.logFile)
        let fileManager = FileManager.default

        try fileManager.createDirectory(
            at: URL(fileURLWithPath: AppPaths.installRoot),
            withIntermediateDirectories: true
        )
        try fileManager.createDirectory(
            at: URL(fileURLWithPath: AppPaths.toolsDirectory),
            withIntermediateDirectories: true
        )
        try fileManager.createDirectory(
            at: URL(fileURLWithPath: AppPaths.uvDataHome),
            withIntermediateDirectories: true
        )
        try fileManager.createDirectory(
            at: URL(fileURLWithPath: AppPaths.stateDirectory),
            withIntermediateDirectories: true
        )
        try fileManager.createDirectory(
            at: URL(fileURLWithPath: AppPaths.installedCLI).deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let executableURL: URL = {
            if executablePath.hasPrefix("/") {
                return URL(fileURLWithPath: executablePath).standardizedFileURL
            }

            let currentDirectory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            return currentDirectory.appendingPathComponent(executablePath).standardizedFileURL
        }()
        let executableDirectory = executableURL.deletingLastPathComponent()
        let daemonSource = executableDirectory.appendingPathComponent("shortsblockd").path
        let addonSource = AppPaths.addonScriptSource(repositoryRoot: repositoryRoot)

        guard fileManager.fileExists(atPath: daemonSource) else {
            throw NSError(
                domain: "ShortsBlock",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "Expected daemon binary at \(daemonSource). Build the package first."]
            )
        }

        guard fileManager.fileExists(atPath: addonSource) else {
            throw NSError(
                domain: "ShortsBlock",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: "Expected addon script at \(addonSource)."]
            )
        }

        try Shell.run("/bin/cp", ["-f", executableURL.path, AppPaths.installedCLI])
        try Shell.run("/bin/cp", ["-f", daemonSource, AppPaths.installedDaemon])
        try Shell.run("/bin/cp", ["-f", addonSource, AppPaths.addonScript])
        try Shell.run("/bin/chmod", ["755", AppPaths.installedCLI, AppPaths.installedDaemon, AppPaths.addonScript])

        let uvPath = try Shell.locate("uv")
        try Shell.run(
            uvPath,
            [
                "tool",
                "install",
                "--force",
                "mitmproxy",
            ]
            ,
            environment: [
                "XDG_DATA_HOME": AppPaths.uvDataHome,
                "XDG_BIN_HOME": AppPaths.toolsDirectory,
            ]
        )

        let services = try ProxyManager.activeNetworkServices()
        guard !services.isEmpty else {
            throw NSError(
                domain: "ShortsBlock",
                code: 5,
                userInfo: [NSLocalizedDescriptionKey: "No active network services found for proxy configuration."]
            )
        }

        let config = RuntimeConfig(
            mitmdumpPath: "\(AppPaths.toolsDirectory)/mitmdump",
            addonScriptPath: AppPaths.addonScript,
            networkServices: services
        )

        try JSONStore.save(config, to: AppPaths.configFile)
        if try JSONStore.loadIfPresent(BlockState.self, from: AppPaths.stateFile) == nil {
            try JSONStore.save(BlockState(), to: AppPaths.stateFile)
        }

        try PFManager.ensureAnchorRegistered(anchorName: config.pfAnchorName, logger: logger)
        try PFManager.reloadMainConfiguration(logger: logger)
        let inactiveRules = PFManager.renderRules(for: config, isActive: false)
        try PFManager.applyRules(inactiveRules, config: config, logger: logger)

        let plist = Launchd.plist(for: config)
        try plist.write(toFile: AppPaths.launchDaemonPlist, atomically: true, encoding: .utf8)
        try Shell.run("/bin/chmod", ["644", AppPaths.launchDaemonPlist])
        try Launchd.bootstrap(config: config, logger: logger)
    }

    public static func uninstall() throws {
        try Privileges.requireRoot()

        guard let config = try JSONStore.loadIfPresent(RuntimeConfig.self, from: AppPaths.configFile) else {
            throw NSError(
                domain: "ShortsBlock",
                code: 6,
                userInfo: [NSLocalizedDescriptionKey: "No installed configuration found."]
            )
        }

        let logger = Logger(logPath: config.logPath)
        let state = try JSONStore.loadIfPresent(BlockState.self, from: AppPaths.stateFile) ?? BlockState()

        if state.isBlocking() {
            throw NSError(
                domain: "ShortsBlock",
                code: 7,
                userInfo: [NSLocalizedDescriptionKey: "Refusing to uninstall while a block is still active until \(DateParsing.render(state.lockedUntil))."]
            )
        }

        try Launchd.bootout(config: config, logger: logger)
        try ProxyManager.restoreSystemProxy(state.previousProxySnapshot, logger: logger)
        let inactiveRules = PFManager.renderRules(for: config, isActive: false)
        try PFManager.applyRules(inactiveRules, config: config, logger: logger)
        try PFManager.unregisterAnchor(anchorName: config.pfAnchorName, logger: logger)
        try PFManager.reloadMainConfiguration(logger: logger)

        let removablePaths = [
            AppPaths.installedCLI,
            AppPaths.installedDaemon,
            AppPaths.addonScript,
            AppPaths.launchDaemonPlist,
            AppPaths.configFile,
            AppPaths.stateFile,
        ]

        for path in removablePaths where FileManager.default.fileExists(atPath: path) {
            try FileManager.default.removeItem(atPath: path)
        }

        let removableDirectories = [
            AppPaths.toolsDirectory,
            AppPaths.uvDataHome,
            AppPaths.mitmConfigurationDirectory,
            AppPaths.installRoot,
            AppPaths.stateDirectory,
        ]

        for path in removableDirectories where FileManager.default.fileExists(atPath: path) {
            try? FileManager.default.removeItem(atPath: path)
        }

        logger.log("Uninstalled shortsblock files; mitmproxy CA certificate left in place")
    }
}
