import SwiftUI

@main
struct SmartHomeApp: App {
    @StateObject private var client = HAClient()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(client)
        }
    }
}