import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var autoPushDelay: Double = 2.0
    @State private var commitPrefix: String = ""
    @State private var notificationsEnabled: Bool = true
    @State private var showDisconnectAlert = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Einstellungen")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(20)

            Divider()

            ScrollView {
                VStack(spacing: 24) {
                    autoPushSection
                    notificationsSection
                    aboutSection
                    dangerZone
                }
                .padding(20)
            }
        }
        .frame(width: 400, height: 500)
        .onAppear {
            loadSettings()
        }
        .alert("GitHub trennen?", isPresented: $showDisconnectAlert) {
            Button("Abbrechen", role: .cancel) {}
            Button("Trennen", role: .destructive) {
                appState.disconnectGitHub()
                dismiss()
            }
        } message: {
            Text("Du musst dann erneut einen Token eingeben.")
        }
    }

    private var autoPushSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Auto-Push", systemImage: "bolt.fill")
                .font(.headline)
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Verzögerung")
                        .font(.subheadline)
                    Spacer()
                    Text("\(Int(autoPushDelay))s")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Slider(value: $autoPushDelay, in: 1...10, step: 1)
                    .onChange(of: autoPushDelay) { _, newValue in
                        saveSettings()
                    }

                Text("Wartezeit nach Änderungen, bevor automatisch gepusht wird.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Commit-Präfix")
                    .font(.subheadline)

                TextField("Update", text: $commitPrefix)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: commitPrefix) { _, _ in
                        saveSettings()
                    }
            }
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }

    private var notificationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Benachrichtigungen", systemImage: "bell.fill")
                .font(.headline)
                .foregroundStyle(.blue)

            Toggle("Desktop-Benachrichtigungen", isOn: $notificationsEnabled)
                .onChange(of: notificationsEnabled) { _, newValue in
                    saveSettings()
                    if newValue {
                        NotificationService.shared.requestAuthorization()
                    }
                }

            Text("Erhalte Benachrichtigungen bei Push-Erfolg oder Fehlern.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Über", systemImage: "info.circle.fill")
                .font(.headline)
                .foregroundStyle(.gray)

            HStack {
                Text("Version")
                Spacer()
                Text("1.0.0")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)

            HStack {
                Text("macOS")
                Spacer()
                Text("15.0+")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }

    private var dangerZone: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Gefahrenzone", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.red)

            Button("GitHub-Verbindung trennen") {
                showDisconnectAlert = true
            }
            .buttonStyle(.bordered)
            .tint(.red)
        }
        .padding(16)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }

    private func loadSettings() {
        autoPushDelay = UserDefaults.standard.double(forKey: "autoPushDelay")
        if autoPushDelay == 0 { autoPushDelay = 2.0 }

        commitPrefix = UserDefaults.standard.string(forKey: "commitPrefix") ?? ""
        notificationsEnabled = UserDefaults.standard.bool(forKey: "notificationsEnabled")
        if !UserDefaults.standard.bool(forKey: "notificationsSet") {
            notificationsEnabled = true
            UserDefaults.standard.set(true, forKey: "notificationsSet")
        }
    }

    private func saveSettings() {
        UserDefaults.standard.set(autoPushDelay, forKey: "autoPushDelay")
        UserDefaults.standard.set(commitPrefix, forKey: "commitPrefix")
        UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled")
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState())
}