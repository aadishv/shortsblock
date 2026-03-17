import Foundation

public enum Launchd {
    public static func plist(for config: RuntimeConfig) -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>\(config.launchdLabel)</string>
            <key>ProgramArguments</key>
            <array>
                <string>\(AppPaths.installedDaemon)</string>
            </array>
            <key>KeepAlive</key>
            <true/>
            <key>RunAtLoad</key>
            <true/>
            <key>StandardOutPath</key>
            <string>\(config.logPath)</string>
            <key>StandardErrorPath</key>
            <string>\(config.logPath)</string>
        </dict>
        </plist>
        """
    }

    public static func bootstrap(config: RuntimeConfig, logger: Logger? = nil) throws {
        _ = try Shell.run("/bin/launchctl", ["bootout", "system/\(config.launchdLabel)"], check: false)
        try Shell.run("/bin/launchctl", ["bootstrap", "system", AppPaths.launchDaemonPlist])
        try Shell.run("/bin/launchctl", ["enable", "system/\(config.launchdLabel)"])
        try Shell.run("/bin/launchctl", ["kickstart", "-k", "system/\(config.launchdLabel)"])
        logger?.log("Bootstrapped launchd daemon \(config.launchdLabel)")
    }

    public static func kickstart(config: RuntimeConfig) throws {
        try Shell.run("/bin/launchctl", ["kickstart", "-k", "system/\(config.launchdLabel)"])
    }

    public static func bootout(config: RuntimeConfig, logger: Logger? = nil) throws {
        _ = try Shell.run("/bin/launchctl", ["bootout", "system/\(config.launchdLabel)"], check: false)
        logger?.log("Booted out launchd daemon \(config.launchdLabel)")
    }
}
