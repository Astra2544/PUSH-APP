import Foundation

struct FolderConfig: Codable {
    let path: String
    let linkedDate: Date
    var lastSyncDate: Date?
    var fileHash: String?
    var remoteUrl: String?

    var hasGitRepository: Bool {
        let gitPath = (path as NSString).appendingPathComponent(".git")
        return FileManager.default.fileExists(atPath: gitPath)
    }

    var displayName: String {
        (path as NSString).lastPathComponent
    }

    var relativePath: String {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(homeDir) {
            return "~" + path.dropFirst(homeDir.count)
        }
        return path
    }
}

extension FolderConfig {
    static let empty = FolderConfig(
        path: "",
        linkedDate: Date(),
        lastSyncDate: nil,
        fileHash: nil,
        remoteUrl: nil
    )
}