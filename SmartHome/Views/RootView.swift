import SwiftUI

struct RootView: View {
    @EnvironmentObject var client: HAClient
    @State private var didRestore = false
    @State private var showSettings = false

    var body: some View {
        Group {
            if client.isConfigured {
                EntityListView(showSettings: $showSettings)
                    .sheet(isPresented: $showSettings) {
                        SettingsView()
                    }
            } else {
                SettingsView()
            }
        }
        .task {
            guard !didRestore else { return }
            didRestore = true
            await client.restore()
        }
    }
}