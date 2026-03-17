import Foundation

public struct ProxyEndpoint: Codable {
    public var enabled: Bool
    public var host: String?
    public var port: Int?

    public init(enabled: Bool, host: String? = nil, port: Int? = nil) {
        self.enabled = enabled
        self.host = host
        self.port = port
    }
}

public struct ProxySnapshot: Codable {
    public var service: String
    public var web: ProxyEndpoint
    public var secureWeb: ProxyEndpoint

    public init(service: String, web: ProxyEndpoint, secureWeb: ProxyEndpoint) {
        self.service = service
        self.web = web
        self.secureWeb = secureWeb
    }
}

public struct RuntimeConfig: Codable {
    public var launchdLabel: String
    public var pfAnchorName: String
    public var proxyHost: String
    public var proxyPort: Int
    public var mitmdumpPath: String
    public var addonScriptPath: String
    public var mitmConfigurationDirectory: String
    public var certificatePath: String
    public var networkServices: [String]
    public var blockedHosts: [String]
    public var blockedPathPrefixes: [String]
    public var logPath: String

    public init(
        launchdLabel: String = "io.aadish.shortsblockd",
        pfAnchorName: String = "io.aadish.shortsblock",
        proxyHost: String = "127.0.0.1",
        proxyPort: Int = 8234,
        mitmdumpPath: String,
        addonScriptPath: String,
        mitmConfigurationDirectory: String = AppPaths.mitmConfigurationDirectory,
        certificatePath: String = AppPaths.mitmCertificate,
        networkServices: [String],
        blockedHosts: [String] = [
            "youtube.com",
            "www.youtube.com",
            "m.youtube.com",
            "youtubei.googleapis.com",
            "www.youtube-nocookie.com",
        ],
        blockedPathPrefixes: [String] = [
            "/shorts/",
        ],
        logPath: String = AppPaths.logFile
    ) {
        self.launchdLabel = launchdLabel
        self.pfAnchorName = pfAnchorName
        self.proxyHost = proxyHost
        self.proxyPort = proxyPort
        self.mitmdumpPath = mitmdumpPath
        self.addonScriptPath = addonScriptPath
        self.mitmConfigurationDirectory = mitmConfigurationDirectory
        self.certificatePath = certificatePath
        self.networkServices = networkServices
        self.blockedHosts = blockedHosts
        self.blockedPathPrefixes = blockedPathPrefixes
        self.logPath = logPath
    }
}

public struct BlockState: Codable {
    public var active: Bool
    public var lockedUntil: Date?
    public var certificateInstalled: Bool
    public var previousProxySnapshot: [ProxySnapshot]
    public var updatedAt: Date
    public var startedAt: Date?

    public init(
        active: Bool = false,
        lockedUntil: Date? = nil,
        certificateInstalled: Bool = false,
        previousProxySnapshot: [ProxySnapshot] = [],
        updatedAt: Date = Date(),
        startedAt: Date? = nil
    ) {
        self.active = active
        self.lockedUntil = lockedUntil
        self.certificateInstalled = certificateInstalled
        self.previousProxySnapshot = previousProxySnapshot
        self.updatedAt = updatedAt
        self.startedAt = startedAt
    }

    public func isBlocking(at date: Date = Date()) -> Bool {
        guard active, let lockedUntil else {
            return false
        }

        return lockedUntil > date
    }
}
