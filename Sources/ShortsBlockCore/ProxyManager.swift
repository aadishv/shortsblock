import Foundation

public enum ProxyManager {
    public static func captureSystemProxy(for services: [String]) throws -> [ProxySnapshot] {
        try services.map { service in
            ProxySnapshot(
                service: service,
                web: try readProxyState(kind: "web", service: service),
                secureWeb: try readProxyState(kind: "secureweb", service: service)
            )
        }
    }

    public static func activeNetworkServices() throws -> [String] {
        let result = try Shell.run("/usr/sbin/networksetup", ["-listallnetworkservices"])

        return result.stdout
            .split(separator: "\n")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .filter { !$0.hasPrefix("An asterisk") }
            .filter { !$0.hasPrefix("*") }
    }

    public static func enableSystemProxy(config: RuntimeConfig, logger: Logger? = nil) throws {
        for service in config.networkServices {
            try Shell.run("/usr/sbin/networksetup", ["-setwebproxy", service, config.proxyHost, "\(config.proxyPort)"])
            try Shell.run("/usr/sbin/networksetup", ["-setsecurewebproxy", service, config.proxyHost, "\(config.proxyPort)"])
            try Shell.run("/usr/sbin/networksetup", ["-setwebproxystate", service, "on"])
            try Shell.run("/usr/sbin/networksetup", ["-setsecurewebproxystate", service, "on"])
        }

        logger?.log("Enabled system proxy on services: \(config.networkServices.joined(separator: ", "))")
    }

    public static func restoreSystemProxy(_ snapshots: [ProxySnapshot], logger: Logger? = nil) throws {
        for snapshot in snapshots {
            try restore(snapshot.web, kind: "web", service: snapshot.service)
            try restore(snapshot.secureWeb, kind: "secureweb", service: snapshot.service)
        }

        if !snapshots.isEmpty {
            logger?.log("Restored previous proxy settings on services: \(snapshots.map(\.service).joined(separator: ", "))")
        }
    }

    private static func readProxyState(kind: String, service: String) throws -> ProxyEndpoint {
        let result = try Shell.run("/usr/sbin/networksetup", ["-get\(kind)proxy", service])
        var enabled = false
        var host: String?
        var port: Int?

        for rawLine in result.stdout.split(separator: "\n") {
            let line = String(rawLine)
            if line.hasPrefix("Enabled:") {
                enabled = line.contains("Yes")
            } else if line.hasPrefix("Server:") {
                let value = line.replacingOccurrences(of: "Server:", with: "").trimmingCharacters(in: .whitespaces)
                host = value.isEmpty ? nil : value
            } else if line.hasPrefix("Port:") {
                let value = line.replacingOccurrences(of: "Port:", with: "").trimmingCharacters(in: .whitespaces)
                port = Int(value)
            }
        }

        return ProxyEndpoint(enabled: enabled, host: host, port: port)
    }

    private static func restore(_ endpoint: ProxyEndpoint, kind: String, service: String) throws {
        let setCommand = "/usr/sbin/networksetup"
        let setter = kind == "web" ? "-setwebproxy" : "-setsecurewebproxy"
        let stateSetter = kind == "web" ? "-setwebproxystate" : "-setsecurewebproxystate"

        if endpoint.enabled, let host = endpoint.host, let port = endpoint.port {
            try Shell.run(setCommand, [setter, service, host, "\(port)"])
            try Shell.run(setCommand, [stateSetter, service, "on"])
        } else {
            try Shell.run(setCommand, [stateSetter, service, "off"], check: false)
        }
    }
}
