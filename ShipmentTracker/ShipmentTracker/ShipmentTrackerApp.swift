import SwiftUI

@main
struct ShipmentTrackerApp: App {
    @StateObject private var authService = AuthService()
    @StateObject private var trackingService: TrackingService

    init() {
        let auth = AuthService()
        _authService = StateObject(wrappedValue: auth)
        _trackingService = StateObject(wrappedValue: TrackingService(authService: auth))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(trackingService)
        }
    }
}
