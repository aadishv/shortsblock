import Foundation

public struct CommandResult: Sendable {
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String
}

public enum ShellError: Error, LocalizedError {
    case commandFailed(path: String, arguments: [String], result: CommandResult)
    case executableNotFound(String)

    public var errorDescription: String? {
        switch self {
        case let .commandFailed(path, arguments, result):
            return "\(path) \(arguments.joined(separator: " ")) failed with exit code \(result.exitCode): \(result.stderr)"
        case let .executableNotFound(name):
            return "Could not find executable: \(name)"
        }
    }
}

public enum Shell {
    @discardableResult
    public static func run(
        _ launchPath: String,
        _ arguments: [String] = [],
        environment: [String: String] = [:],
        currentDirectory: String? = nil,
        check: Bool = true
    ) throws -> CommandResult {
        let process = Process()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        if !environment.isEmpty {
            process.environment = ProcessInfo.processInfo.environment.merging(environment) { _, new in new }
        }

        if let currentDirectory {
            process.currentDirectoryURL = URL(fileURLWithPath: currentDirectory)
        }

        try process.run()
        process.waitUntilExit()

        let stdout = String(data: stdoutPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let stderr = String(data: stderrPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let result = CommandResult(exitCode: process.terminationStatus, stdout: stdout, stderr: stderr)

        if check, result.exitCode != 0 {
            throw ShellError.commandFailed(path: launchPath, arguments: arguments, result: result)
        }

        return result
    }

    public static func locate(_ name: String) throws -> String {
        let result = try run("/usr/bin/which", [name], check: false)
        let path = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)

        guard result.exitCode == 0, !path.isEmpty else {
            throw ShellError.executableNotFound(name)
        }

        return path
    }
}
