import Foundation

public enum AppPaths {
    public static let installRoot = "/usr/local/libexec/shortsblock"
    public static let toolsDirectory = "\(installRoot)/tools"
    public static let uvDataHome = "\(installRoot)/uv-data"
    public static let addonScript = "\(installRoot)/shortsblock_addon.py"
    public static let logFile = "/var/log/shortsblock.log"
    public static let stateDirectory = "/var/db/shortsblock"
    public static let stateFile = "\(stateDirectory)/state.json"
    public static let configFile = "\(stateDirectory)/config.json"
    public static let mitmConfigurationDirectory = "\(stateDirectory)/mitmproxy"
    public static let mitmCertificate = "\(mitmConfigurationDirectory)/mitmproxy-ca-cert.pem"
    public static let launchDaemonPlist = "/Library/LaunchDaemons/io.aadish.shortsblockd.plist"
    public static let pfAnchorFile = "/etc/pf.anchors/io.aadish.shortsblock"
    public static let pfMainConfig = "/etc/pf.conf"
    public static let installedCLI = "/usr/local/bin/shortsblock"
    public static let installedDaemon = "/usr/local/bin/shortsblockd"

    public static func addonScriptSource(repositoryRoot: String) -> String {
        "\(repositoryRoot)/Support/shortsblock_addon.py"
    }
}
