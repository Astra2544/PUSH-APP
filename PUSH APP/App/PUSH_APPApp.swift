import SwiftUI

@main
struct PUSH_APPApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 480, height: 600)
        .commands {
            CommandGroup(replacing: .newItem) { }

            CommandMenu("Push") {
                Button("Push Now") {
                    appState.performPush()
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Divider()

                Button("Toggle Auto-Push") {
                    appState.toggleAutoPush()
                }
                .keyboardShortcut("a", modifiers: [.command])
            }
        }
    }
}

class AppState: ObservableObject {
    @Published var isGitHubConnected: Bool = false
    @Published var githubUsername: String = ""
    @Published var linkedFolderPath: String = ""
    @Published var pushState: PushState = .idle
    @Published var autoPushEnabled: Bool = false
    @Published var lastPushDate: Date?

    private let keychainService = KeychainService()
    private let gitService = GitService()
    private let fileWatcher = FileWatcherService()
    private let notificationService = NotificationService()

    private var folderDebounceTimer: Timer?

    init() {
        loadSavedState()
        requestNotificationPermission()
    }

    private func loadSavedState() {
        linkedFolderPath = UserDefaults.standard.string(forKey: "linkedFolderPath") ?? ""
        autoPushEnabled = UserDefaults.standard.bool(forKey: "autoPushEnabled")

        if let token = keychainService.loadToken() {
            validateToken(token)
        }

        if autoPushEnabled && !linkedFolderPath.isEmpty {
            startFileWatcher()
        }
    }

    private func validateToken(_ token: String) {
        Task {
            do {
                let username = try await gitService.validateToken(token)
                await MainActor.run {
                    self.isGitHubConnected = true
                    self.githubUsername = username
                }
            } catch {
                await MainActor.run {
                    self.isGitHubConnected = false
                    self.githubUsername = ""
                }
            }
        }
    }

    func connectGitHub(token: String) {
        Task {
            do {
                let username = try await gitService.validateToken(token)
                if keychainService.saveToken(token) {
                    await MainActor.run {
                        self.isGitHubConnected = true
                        self.githubUsername = username
                    }
                }
            } catch {
                throw error
            }
        }
    }

    func disconnectGitHub() {
        keychainService.deleteToken()
        isGitHubConnected = false
        githubUsername = ""
        pushState = .idle
        stopFileWatcher()
    }

    func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Wähle einen Ordner zum Verknüpfen"
        panel.prompt = "Auswählen"

        if panel.runModal() == .OK, let url = panel.url {
            linkedFolderPath = url.path
            UserDefaults.standard.set(url.path, forKey: "linkedFolderPath")

            if autoPushEnabled {
                startFileWatcher()
            }
        }
    }

    func performPush() {
        guard !linkedFolderPath.isEmpty else {
            pushState = .error("Kein Ordner ausgewählt")
            return
        }

        pushState = .pushing

        Task {
            do {
                try await gitService.pushFolder(linkedFolderPath, autoPush: false)
                await MainActor.run {
                    self.pushState = .synced
                    self.lastPushDate = Date()
                    self.notificationService.sendNotification(
                        title: "Push erfolgreich",
                        body: "Änderungen wurden zu GitHub gepusht."
                    )
                }
            } catch {
                await MainActor.run {
                    self.pushState = .error(error.localizedDescription)
                    self.notificationService.sendNotification(
                        title: "Push fehlgeschlagen",
                        body: error.localizedDescription
                    )
                }
            }
        }
    }

    func toggleAutoPush() {
        autoPushEnabled.toggle()
        UserDefaults.standard.set(autoPushEnabled, forKey: "autoPushEnabled")

        if autoPushEnabled && !linkedFolderPath.isEmpty {
            startFileWatcher()
        } else {
            stopFileWatcher()
        }
    }

    private func startFileWatcher() {
        fileWatcher.startMonitoring(path: linkedFolderPath) { [weak self] in
            self?.handleFileChange()
        }
    }

    private func stopFileWatcher() {
        fileWatcher.stopMonitoring()
    }

    private func handleFileChange() {
        folderDebounceTimer?.invalidate()
        folderDebounceTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            self?.performAutoPush()
        }
    }

    private func performAutoPush() {
        guard autoPushEnabled else { return }

        pushState = .autoPushing

        Task {
            do {
                try await gitService.pushFolder(linkedFolderPath, autoPush: true)
                await MainActor.run {
                    self.pushState = .synced
                    self.lastPushDate = Date()
                    self.notificationService.sendNotification(
                        title: "Auto-Push",
                        body: "Änderungen automatisch zu GitHub synchronisiert."
                    )
                }
            } catch {
                await MainActor.run {
                    self.pushState = .error(error.localizedDescription)
                }
            }
        }
    }

    private func requestNotificationPermission() {
        notificationService.requestAuthorization()
    }
}

enum PushState: Equatable {
    case idle
    case synced
    case pushing
    case autoPushing
    case error(String)

    var description: String {
        switch self {
        case .idle: return "Bereit"
        case .synced: return "Synchronisiert"
        case .pushing: return "Push läuft..."
        case .autoPushing: return "Auto-Push läuft..."
        case .error(let msg): return "Fehler: \(msg)"
        }
    }

    var icon: String {
        switch self {
        case .idle: return "checkmark.circle"
        case .synced: return "checkmark.circle.fill"
        case .pushing, .autoPushing: return "arrow.triangle.2.circlepath"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    var color: String {
        switch self {
        case .idle: return "gray"
        case .synced: return "green"
        case .pushing, .autoPushing: return "blue"
        case .error: return "red"
        }
    }
}