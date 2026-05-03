import Foundation

struct FileChangeState: Codable {
    var lastHash: String
    var lastPushDate: Date?
    var changedFiles: [String]

    static func initial() -> FileChangeState {
        FileChangeState(lastHash: "", lastPushDate: nil, changedFiles: [])
    }
}

struct PushResult {
    let success: Bool
    let commitSHA: String?
    let commitMessage: String
    let pushedFiles: Int
    let timestamp: Date

    static func success(commitSHA: String?, files: Int) -> PushResult {
        PushResult(
            success: true,
            commitSHA: commitSHA,
            commitMessage: "Pushed \(files) files",
            pushedFiles: files,
            timestamp: Date()
        )
    }

    static func failure(message: String) -> PushResult {
        PushResult(
            success: false,
            commitSHA: nil,
            commitMessage: message,
            pushedFiles: 0,
            timestamp: Date()
        )
    }
}

struct GitStatus {
    var isGitRepository: Bool
    var hasRemote: Bool
    var currentBranch: String
    var remoteUrl: String?
    var pendingChanges: Int
    var lastCommitDate: Date?

    var statusDescription: String {
        if !isGitRepository {
            return "Kein Git Repository"
        }
        if !hasRemote {
            return "Kein Remote konfiguriert"
        }
        return "\(currentBranch) • \(pendingChanges) Änderungen"
    }
}