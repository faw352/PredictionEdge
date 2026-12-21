import SwiftUI

@main
struct PredictionEdgeApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .tint(Theme.accent)
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ChecklistView(selectedTab: $selectedTab)
                .tabItem { Label("Check", systemImage: "checkmark.shield") }
                .tag(0)

            ModelView()
                .tabItem { Label("Model", systemImage: "function") }
                .tag(1)

            SizeView()
                .tabItem { Label("Size", systemImage: "scalemass") }
                .tag(2)

            JournalView()
                .tabItem { Label("Journal", systemImage: "chart.xyaxis.line") }
                .tag(3)

            GuideView()
                .tabItem { Label("Guide", systemImage: "book") }
                .tag(4)
        }
    }
}
