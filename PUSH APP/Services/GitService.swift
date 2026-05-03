import Foundation

actor GitService {
    private let baseURL = "https://api.github.com"

    enum GitServiceError: Error, LocalizedError {
        case invalidToken
        case networkError(String)
        case notGitRepository
        case noRemoteConfigured
        case pushFailed(String)
        case commitFailed(String)
        case branchNotFound

        var errorDescription: String? {
            switch self {
            case .invalidToken:
                return "Ungültiger GitHub Token"
            case .networkError(let msg):
                return "Netzwerkfehler: \(msg)"
            case .notGitRepository:
                return "Der Ordner ist kein Git Repository"
            case .noRemoteConfigured:
                return "Kein Remote konfiguriert"
            case .pushFailed(let msg):
                return "Push fehlgeschlagen: \(msg)"
            case .commitFailed(let msg):
                return "Commit fehlgeschlagen: \(msg)"
            case .branchNotFound:
                return "Branch nicht gefunden"
            }
        }
    }

    func validateToken(_ token: String) async throws -> String {
        guard !token.isEmpty else {
            throw GitServiceError.invalidToken
        }

        guard let url = URL(string: "\(baseURL)/user") else {
            throw GitServiceError.networkError("Ungültige URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw GitServiceError.networkError("Ungültige Antwort")
            }

            switch httpResponse.statusCode {
            case 200:
                let user = try JSONDecoder().decode(GitHubUser.self, from: data)
                return user.login
            case 401:
                throw GitServiceError.invalidToken
            case 403:
                throw GitServiceError.networkError("Zugriff verweigert (Rate Limit?)")
            default:
                throw GitServiceError.networkError("Status: \(httpResponse.statusCode)")
            }
        } catch let error as GitServiceError {
            throw error
        } catch {
            throw GitServiceError.networkError(error.localizedDescription)
        }
    }

    func pushFolder(_ folderPath: String, autoPush: Bool) async throws {
        let fileManager = FileManager.default
        let folderURL = URL(fileURLWithPath: folderPath)

        guard fileManager.fileExists(atPath: folderPath) else {
            throw GitServiceError.networkError("Ordner existiert nicht")
        }

        let gitPath = folderURL.appendingPathComponent(".git")
        if !fileManager.fileExists(atPath: gitPath.path) {
            try await initializeGitRepository(at: folderURL)
        }

        try await configureGitCredentials(at: folderURL)

        let status = try await getGitStatus(in: folderPath)

        if status.pendingChanges == 0 && !autoPush {
            throw GitServiceError.pushFailed("Keine Änderungen zum Pushen")
        }

        let commitMessage = autoPush
            ? "Auto-sync: \(formatDate(Date()))"
            : "Manual push: \(formatDate(Date()))"

        try await stageAndCommit(at: folderURL, message: commitMessage)
        try await pushToRemote(at: folderURL)
    }

    private func initializeGitRepository(at folderURL: URL) async throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["init"]
        process.currentDirectoryURL = folderURL

        try await runProcess(process)
    }

    private func configureGitCredentials(at folderURL: URL) async throws {
        let configProcess = Process()
        configProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        configProcess.arguments = ["config", "credential.helper", "store"]
        configProcess.currentDirectoryURL = folderURL

        try? await runProcess(configProcess)
    }

    func getGitStatus(in folderPath: String) async throws -> GitStatus {
        let folderURL = URL(fileURLWithPath: folderPath)
        let gitPath = folderURL.appendingPathComponent(".git")

        let fileManager = FileManager.default
        let isGitRepo = fileManager.fileExists(atPath: gitPath.path)

        if !isGitRepo {
            return GitStatus(
                isGitRepository: false,
                hasRemote: false,
                currentBranch: "",
                remoteUrl: nil,
                pendingChanges: 0,
                lastCommitDate: nil
            )
        }

        let branchProcess = Process()
        branchProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        branchProcess.arguments = ["branch", "--show-current"]
        branchProcess.currentDirectoryURL = folderURL

        let branchOutput = try await runProcess(branchProcess)
        let currentBranch = String(branchOutput.trimmingCharacters(in: .whitespacesAndNewlines))

        let remoteProcess = Process()
        remoteProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        remoteProcess.arguments = ["remote", "get-url", "origin"]
        remoteProcess.currentDirectoryURL = folderURL

        var remoteUrl: String? = nil
        do {
            let remoteOutput = try await runProcess(remoteProcess)
            remoteUrl = remoteOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            remoteUrl = nil
        }

        let statusProcess = Process()
        statusProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        statusProcess.arguments = ["status", "--porcelain"]
        statusProcess.currentDirectoryURL = folderURL

        let statusOutput = try await runProcess(statusProcess)
        let pendingChanges = statusOutput.components(separatedBy: "\n")
            .filter { !$0.isEmpty }
            .count

        let logProcess = Process()
        logProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        logProcess.arguments = ["log", "-1", "--format=%ci", "HEAD"]
        logProcess.currentDirectoryURL = folderURL

        var lastCommitDate: Date? = nil
        do {
            let logOutput = try await runProcess(logProcess)
            let dateString = logOutput.trimmingCharacters(in: .whitespacesAndNewlines)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime]
            lastCommitDate = formatter.date(from: dateString)
        } catch {
            lastCommitDate = nil
        }

        return GitStatus(
            isGitRepository: true,
            hasRemote: remoteUrl != nil,
            currentBranch: currentBranch,
            remoteUrl: remoteUrl,
            pendingChanges: pendingChanges,
            lastCommitDate: lastCommitDate
        )
    }

    private func stageAndCommit(at folderURL: URL, message: String) async throws {
        let addProcess = Process()
        addProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        addProcess.arguments = ["add", "-A"]
        addProcess.currentDirectoryURL = folderURL

        _ = try await runProcess(addProcess)

        let commitProcess = Process()
        commitProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        commitProcess.arguments = ["commit", "-m", message, "--allow-empty"]
        commitProcess.currentDirectoryURL = folderURL

        _ = try await runProcess(commitProcess)
    }

    private func pushToRemote(at folderURL: URL) async throws {
        let pushProcess = Process()
        pushProcess.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        pushProcess.arguments = ["push", "-u", "origin", "HEAD"]
        pushProcess.currentDirectoryURL = folderURL

        do {
            _ = try await runProcess(pushProcess)
        } catch {
            let pushProcess2 = Process()
            pushProcess2.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            pushProcess2.arguments = ["push"]
            pushProcess2.currentDirectoryURL = folderURL

            _ = try await runProcess(pushProcess2)
        }
    }

    private func runProcess(_ process: Process) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: GitServiceError.pushFailed(error.localizedDescription))
                return
            }

            process.waitUntilCompletion { exitCode in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                if exitCode == 0 {
                    continuation.resume(returning: output)
                } else {
                    let errorMessage = output.isEmpty ? "Unknown error (exit: \(exitCode))" : output
                    continuation.resume(throwing: GitServiceError.pushFailed(errorMessage))
                }
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "de_DE")
        return formatter.string(from: date)
    }
}

extension Process {
    func waitUntilCompletion(with handler: @escaping (Int32) -> Void) {
        DispatchQueue.global().async {
            self.waitUntilExit()
            handler(self.terminationStatus)
        }
    }
}