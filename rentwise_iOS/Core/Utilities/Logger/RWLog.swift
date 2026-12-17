import Foundation
import os

/// Centralized logging wrapper over the unified os.Log system.
/// Use a category per subsystem to keep logs filterable in Console.app.
enum RWLog {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "rentwise"

    static let app = Logger(subsystem: subsystem, category: "app")
    static let network = Logger(subsystem: subsystem, category: "network")
    static let analytics = Logger(subsystem: subsystem, category: "analytics")
    static let persistence = Logger(subsystem: subsystem, category: "persistence")
    static let ai = Logger(subsystem: subsystem, category: "ai")

    /// Debug-level logging, compiled out of release builds.
    static func debug(_ logger: Logger, _ message: String) {
        #if DEBUG
        logger.debug("\(message, privacy: .public)")
        #endif
    }

    static func error(_ logger: Logger, _ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
