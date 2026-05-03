import Foundation
import os.log

final class Logger {
    static let shared = Logger()

    private let subsystem = "com.pushapp.macos"

    private lazy var generalLog = OSLog(subsystem: subsystem, category: "general")
    private lazy var gitLog = OSLog(subsystem: subsystem, category: "git")
    private lazy var networkLog = OSLog(subsystem: subsystem, category: "network")
    private lazy var fileWatcherLog = OSLog(subsystem: subsystem, category: "fileWatcher")

    enum Category {
        case general
        case git
        case network
        case fileWatcher
    }

    enum Level {
        case debug
        case info
        case warning
        case error

        var osLogType: OSLogType {
            switch self {
            case .debug: return .debug
            case .info: return .info
            case .warning: return .default
            case .error: return .error
            }
        }
    }

    private func log(_ message: String, category: Category, level: Level) {
        let log: OSLog
        switch category {
        case .general: log = generalLog
        case .git: log = gitLog
        case .network: log = networkLog
        case .fileWatcher: log = fileWatcherLog
        }

        os_log("%{public}@", log: log, type: level.osLogType, message)
    }

    func debug(_ message: String, category: Category = .general) {
        #if DEBUG
        log(message, category: category, level: .debug)
        #endif
    }

    func info(_ message: String, category: Category = .general) {
        log(message, category: category, level: .info)
    }

    func warning(_ message: String, category: Category = .general) {
        log(message, category: category, level: .warning)
    }

    func error(_ message: String, category: Category = .general) {
        log(message, category: category, level: .error)
    }

    func error(_ error: Error, context: String? = nil, category: Category = .general) {
        let message: String
        if let context = context {
            message = "\(context): \(error.localizedDescription)"
        } else {
            message = error.localizedDescription
        }
        log(message, category: category, level: .error)
    }
}

extension Logger {
    func logPushStarted(autoPush: Bool) {
        let mode = autoPush ? "Auto-Push" : "Manual Push"
        info("\(mode) started", category: .git)
    }

    func logPushCompleted(success: Bool, filesPushed: Int) {
        let status = success ? "succeeded" : "failed"
        info("Push \(status), files: \(filesPushed)", category: .git)
    }

    func logFileChange(path: String) {
        debug("File changed: \(path)", category: .fileWatcher)
    }

    func logNetworkError(_ error: Error) {
        self.error(error, context: "Network", category: .network)
    }

    func logTokenValidation(success: Bool, username: String?) {
        if success {
            info("Token valid, user: \(username ?? "unknown")", category: .general)
        } else {
            warning("Token validation failed", category: .general)
        }
    }
}