import Foundation

public enum DateParsing {
    public static func parseDeadline(from arguments: [String]) throws -> Date {
        if let untilIndex = arguments.firstIndex(of: "--until") {
            let valueIndex = arguments.index(after: untilIndex)
            guard valueIndex < arguments.endIndex else {
                throw usageError("Expected a value after --until")
            }

            return try parseDate(arguments[valueIndex])
        }

        if let daysIndex = arguments.firstIndex(of: "--days") {
            let valueIndex = arguments.index(after: daysIndex)
            guard valueIndex < arguments.endIndex else {
                throw usageError("Expected a value after --days")
            }

            guard let days = Int(arguments[valueIndex]), days > 0 else {
                throw usageError("--days must be a positive integer")
            }

            return Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
        }

        if let hoursIndex = arguments.firstIndex(of: "--hours") {
            let valueIndex = arguments.index(after: hoursIndex)
            guard valueIndex < arguments.endIndex else {
                throw usageError("Expected a value after --hours")
            }

            guard let hours = Int(arguments[valueIndex]), hours > 0 else {
                throw usageError("--hours must be a positive integer")
            }

            return Calendar.current.date(byAdding: .hour, value: hours, to: Date()) ?? Date()
        }

        if let minutesIndex = arguments.firstIndex(of: "--minutes") {
            let valueIndex = arguments.index(after: minutesIndex)
            guard valueIndex < arguments.endIndex else {
                throw usageError("Expected a value after --minutes")
            }

            guard let minutes = Int(arguments[valueIndex]), minutes > 0 else {
                throw usageError("--minutes must be a positive integer")
            }

            return Calendar.current.date(byAdding: .minute, value: minutes, to: Date()) ?? Date()
        }

        throw usageError("Pass one of --until YYYY-MM-DD, --days N, --hours N, or --minutes N")
    }

    public static func render(_ date: Date?) -> String {
        guard let date else {
            return "not set"
        }

        return formatter.string(from: date)
    }

    private static func parseDate(_ value: String) throws -> Date {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"

        guard let date = formatter.date(from: value) else {
            throw usageError("Invalid date \(value). Use YYYY-MM-DD.")
        }

        return Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: date) ?? date
    }

    private static func usageError(_ message: String) -> NSError {
        NSError(
            domain: "ShortsBlock",
            code: 2,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter
    }()
}
