import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var trackingService: TrackingService
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Track", systemImage: "magnifyingglass")
                }
                .tag(0)

            SavedShipmentsView()
                .tabItem {
                    Label("Saved", systemImage: "bookmark.fill")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(2)
        }
        .overlay {
            if !authService.isAuthenticated {
                NotConfiguredBanner()
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 8)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }
}

struct NotConfiguredBanner: View {
    @EnvironmentObject var authService: AuthService

    var body: some View {
        if !authService.isAuthenticated {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
                Text("API not configured — go to Settings")
                    .font(.footnote)
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.red.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal)
        }
    }
}
