import Foundation
import ShortsBlockCore

@main
struct ShortsBlockDaemon {
    static func main() {
        do {
            try run()
        } catch {
            fputs("shortsblockd: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    private static func run() throws {
        try Privileges.requireRoot()

        guard let config = try JSONStore.loadIfPresent(RuntimeConfig.self, from: AppPaths.configFile) else {
            throw NSError(
                domain: "ShortsBlock",
                code: 12,
                userInfo: [NSLocalizedDescriptionKey: "No runtime config found at \(AppPaths.configFile)."]
            )
        }

        let logger = Logger(logPath: config.logPath)
        let proxySupervisor = ProxySupervisor(logger: logger)

        logger.log("shortsblockd started")

        while true {
            do {
                var state = try JSONStore.loadIfPresent(BlockState.self, from: AppPaths.stateFile) ?? BlockState()

                if state.isBlocking() {
                    try proxySupervisor.ensureRunning(config: config)
                    try ProxyManager.enableSystemProxy(config: config, logger: logger)
                    let rules = PFManager.renderRules(for: config, isActive: true)
                    try PFManager.applyRules(rules, config: config, logger: logger)
                } else {
                    if state.active {
                        state.active = false
                        state.updatedAt = Date()
                        try JSONStore.save(state, to: AppPaths.stateFile)
                        logger.log("Active block expired at \(DateParsing.render(state.lockedUntil))")
                    }

                    proxySupervisor.stop()
                    try ProxyManager.restoreSystemProxy(state.previousProxySnapshot, logger: logger)
                    if !state.previousProxySnapshot.isEmpty {
                        state.previousProxySnapshot = []
                        try JSONStore.save(state, to: AppPaths.stateFile)
                    }
                    let rules = PFManager.renderRules(for: config, isActive: false)
                    try PFManager.applyRules(rules, config: config, logger: logger)
                }
            } catch {
                logger.log("Daemon loop error: \(error.localizedDescription)")
            }

            Thread.sleep(forTimeInterval: 10)
        }
    }
}
