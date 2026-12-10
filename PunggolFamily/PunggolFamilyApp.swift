import SwiftUI

@main
struct PunggolFamilyApp: App {
    @State private var app = AppState()
    var body: some Scene {
        WindowGroup {
            Group {
                if let s = ShotMode.current, !["welcome", "discover", "map", "saved", "community", "org"].contains(s) { ShotMode.screen(s, app) }
                else if !app.onboarded { NavigationStack { WelcomeView() } }
                else { MainTabs() }
            }
            .environment(app)
            .tint(.brand)
            .onAppear { ShotMode.apply(app) }
            .fullScreenCover(isPresented: Binding(get: { app.organiser && app.onboarded }, set: { app.organiser = $0 })) {
                NavigationStack { OrgDashboard() }.environment(app).tint(.brand)
            }
        }
    }
}

struct MainTabs: View {
    @Environment(AppState.self) var app
    var body: some View {
        @Bindable var app = app
        TabView(selection: $app.tab) {
            NavigationStack { DiscoverView() }.tabItem { Label("Discover", systemImage: "house") }.tag(0)
            NavigationStack { MapScreen() }.tabItem { Label("Map", systemImage: "map") }.tag(1)
            NavigationStack { SavedView() }.tabItem { Label("Saved", systemImage: "bookmark") }.tag(2)
            NavigationStack { CommunityView() }.tabItem { Label("Community", systemImage: "person.2") }.tag(3)
        }
    }
}
