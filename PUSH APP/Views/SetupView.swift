import SwiftUI

struct SetupView: View {
    @EnvironmentObject var appState: AppState
    @State private var token = ""
    @State private var isValidating = false
    @State private var errorMessage: String?
    @State private var showHelp = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.blue)

            Text("PUSH APP")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text("Verbindung zu GitHub herstellen")
                .font(.body)
                .foregroundStyle(.secondary)

            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("GitHub Personal Access Token")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack {
                        SecureField("ghp_xxxxxxxxxxxxxxxxxxxx", text: $token)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))

                        Button(action: { showHelp = true }) {
                            Image(systemName: "questionmark.circle")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Hilfe zum Token")
                    }
                }

                if let error = errorMessage {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    .padding(12)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(8)
                }

                Button(action: connect) {
                    HStack {
                        if isValidating {
                            ProgressView()
                                .scaleEffect(0.7)
                        }
                        Text(isValidating ? "Verbinde..." : "Verbinden")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(token.isEmpty || isValidating)
                .controlSize(.large)
            }
            .padding(32)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 4)

            Spacer()

            Text("Dein Token wird sicher im Keychain gespeichert")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(40)
        .sheet(isPresented: $showHelp) {
            TokenHelpView()
        }
    }

    private func connect() {
        guard !token.isEmpty else { return }

        isValidating = true
        errorMessage = nil

        Task {
            do {
                try await appState.connectGitHub(token: token)
                await MainActor.run {
                    isValidating = false
                }
            } catch {
                await MainActor.run {
                    isValidating = false
                    errorMessage = "Ungültiger Token oder Netzwerkfehler"
                    appState.isGitHubConnected = false
                }
            }
        }
    }
}

struct TokenHelpView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("GitHub Token erstellen")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button("Schließen") {
                    dismiss()
                }
                .buttonStyle(.plain)
            }

            Divider()

            VStack(alignment: .leading, spacing: 16) {
                Text("So erstellst du ein Personal Access Token:")
                    .font(.headline)

                Group {
                    Text("1. Gehe zu GitHub → Settings → Developer settings")
                    Text("2. Klicke auf 'Personal access tokens' → 'Tokens (classic)'")
                    Text("3. Klicke 'Generate new token'")
                    Text("4. Wähle 'repo' scope (voller Repository-Zugriff)")
                    Text("5. Kopiere den Token und füge ihn hier ein")
                }
                .font(.body)
                .foregroundStyle(.secondary)
            }

            Divider()

            HStack {
                Image(systemName: "shield.checkered")
                    .foregroundStyle(.green)
                Text("Dein Token wird sicher im macOS Keychain gespeichert")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(24)
        .frame(width: 500, height: 350)
    }
}

#Preview {
    SetupView()
        .environmentObject(AppState())
}