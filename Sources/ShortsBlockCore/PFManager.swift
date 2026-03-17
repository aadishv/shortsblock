import Foundation

public enum PFManager {
    public static func ensureAnchorRegistered(anchorName: String, logger: Logger? = nil) throws {
        let contents = try String(contentsOfFile: AppPaths.pfMainConfig, encoding: .utf8)
        let anchorLine = "anchor \"\(anchorName)\""
        let loadLine = "load anchor \"\(anchorName)\" from \"\(AppPaths.pfAnchorFile)\""

        var updated = contents
        var changed = false

        if !contents.contains(anchorLine) {
            updated.append("\n\(anchorLine)\n")
            changed = true
        }

        if !contents.contains(loadLine) {
            updated.append("\(loadLine)\n")
            changed = true
        }

        if changed {
            try updated.write(toFile: AppPaths.pfMainConfig, atomically: true, encoding: .utf8)
            logger?.log("Registered PF anchor \(anchorName) in \(AppPaths.pfMainConfig)")
        }
    }

    public static func reloadMainConfiguration(logger: Logger? = nil) throws {
        _ = try Shell.run("/sbin/pfctl", ["-f", AppPaths.pfMainConfig], check: false)
        _ = try Shell.run("/sbin/pfctl", ["-e"], check: false)
        logger?.log("Reloaded main PF configuration")
    }

    public static func unregisterAnchor(anchorName: String, logger: Logger? = nil) throws {
        let contents = try String(contentsOfFile: AppPaths.pfMainConfig, encoding: .utf8)
        let anchorLine = "anchor \"\(anchorName)\""
        let loadLine = "load anchor \"\(anchorName)\" from \"\(AppPaths.pfAnchorFile)\""

        let updated = contents
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { line in
                let value = String(line)
                return value != anchorLine && value != loadLine
            }
            .joined(separator: "\n")

        if updated != contents {
            try updated.write(toFile: AppPaths.pfMainConfig, atomically: true, encoding: .utf8)
            logger?.log("Removed PF anchor \(anchorName) from \(AppPaths.pfMainConfig)")
        }
    }

    public static func renderRules(for config: RuntimeConfig, isActive: Bool) -> String {
        let joinedHosts = config.blockedHosts.joined(separator: ", ")

        guard isActive else {
            return """
            table <shortsblock_youtube> persist { \(joinedHosts) }

            """
        }

        return """
        table <shortsblock_youtube> persist { \(joinedHosts) }
        pass quick on lo0 all
        block drop out quick proto udp from any to <shortsblock_youtube> port 443
        block drop out quick proto tcp from any to <shortsblock_youtube> port { 80, 443 } user != root

        """
    }

    public static func applyRules(_ rules: String, config: RuntimeConfig, logger: Logger? = nil) throws {
        try FileManager.default.createDirectory(
            at: URL(fileURLWithPath: AppPaths.pfAnchorFile).deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try rules.write(toFile: AppPaths.pfAnchorFile, atomically: true, encoding: .utf8)

        _ = try Shell.run("/sbin/pfctl", ["-e"], check: false)
        _ = try Shell.run("/sbin/pfctl", ["-a", config.pfAnchorName, "-f", AppPaths.pfAnchorFile])
        logger?.log("Applied PF rules for anchor \(config.pfAnchorName)")
    }
}
