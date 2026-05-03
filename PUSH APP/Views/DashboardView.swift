import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @Binding var showingSettings: Bool

    var body: some View {
        VStack(spacing: 0) {
            HeaderView(showingSettings: $showingSettings)

            ScrollView {
                VStack(spacing: 20) {
                    GitHubStatusCard()

                    FolderCard()

                    if !appState.linkedFolderPath.isEmpty {
                        StatusCard()
                    }

                    AutoPushCard()

                    PushButtonView()
                }
                .padding(20)
            }
        }
    }
}

struct HeaderView: View {
    @Binding var showingSettings: Bool

    var body: some View {
        HStack {
            Image(systemName: "arrow.up.circle.fill")
                .font(.title2)
                .foregroundStyle(.blue)

            Text("PUSH APP")
                .font(.title3)
                .fontWeight(.semibold)

            Spacer()

            Button(action: { showingSettings = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Einstellungen")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color(NSColor.controlBackgroundColor))
    }
}

struct GitHubStatusCard: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(appState.isGitHubConnected ? Color.green : Color.red)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text("GitHub")
                    .font(.subheadline)
                    .fontWeight(.medium)

                if appState.isGitHubConnected {
                    Text("@\(appState.githubUsername)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Nicht verbunden")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if appState.isGitHubConnected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct FolderCard: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "folder.fill")
                    .foregroundStyle(.blue)

                Text("Verknüpfter Ordner")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Button("Ändern") {
                    appState.selectFolder()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            if !appState.linkedFolderPath.isEmpty {
                Text(appState.linkedFolderPath)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            } else {
                Text("Kein Ordner ausgewählt")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
        .onTapGesture {
            if appState.linkedFolderPath.isEmpty {
                appState.selectFolder()
            }
        }
    }
}

struct StatusCard: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.blue)

                Text("Status")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                StatusBadge(state: appState.pushState)
            }

            if let lastPush = appState.lastPushDate {
                Text("Letzter Push: \(timeAgo(from: lastPush))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }

    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct AutoPushCard: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HStack {
            Image(systemName: appState.autoPushEnabled ? "bolt.fill" : "bolt.slash")
                .foregroundStyle(appState.autoPushEnabled ? .orange : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text("Auto-Push")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(appState.autoPushEnabled ? "Erkennt Änderungen automatisch" : "Deaktiviert")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: $appState.autoPushEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct PushButtonView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Button(action: {
            appState.performPush()
        }) {
            HStack {
                if case .pushing = appState.pushState {
                    ProgressView()
                        .scaleEffect(0.8)
                        .progressViewStyle(.circular)
                } else {
                    Image(systemName: "arrow.up.circle.fill")
                }

                Text(buttonTitle)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!canPush)
    }

    private var canPush: Bool {
        !appState.linkedFolderPath.isEmpty &&
        appState.isGitHubConnected &&
        appState.pushState != .pushing &&
        appState.pushState != .autoPushing
    }

    private var buttonTitle: String {
        switch appState.pushState {
        case .idle:
            return "Push Now"
        case .synced:
            return "Erneut pushen"
        case .pushing:
            return "Push läuft..."
        case .autoPushing:
            return "Auto-Push läuft..."
        case .error:
            return "Erneut versuchen"
        }
    }
}

#Preview {
    DashboardView(showingSettings: .constant(false))
        .environmentObject(AppState())
}