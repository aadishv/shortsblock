import Darwin
import Foundation

public enum Privileges {
    public static func requireRoot() throws {
        guard getuid() == 0 else {
            throw NSError(
                domain: "ShortsBlock",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "This command must be run as root."]
            )
        }
    }
}
