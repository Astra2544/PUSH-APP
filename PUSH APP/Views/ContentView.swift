import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingSettings = false

    var body: some View {
        ZStack {
            if appState.isGitHubConnected {
                DashboardView(showingSettings: $showingSettings)
            } else {
                SetupView()
            }
        }
        .frame(minWidth: 450, minHeight: 500)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}