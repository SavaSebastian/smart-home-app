import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var client: HAClient
    @Environment(\.dismiss) private var dismiss

    @State private var url = ""
    @State private var token = ""
    @State private var testing = false
    @State private var error: String?

    private var isEmbedded: Bool { client.isConfigured }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://homeassistant.local:8123", text: $url)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    SecureField("Long-lived access token", text: $token)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Home Assistant")
                } footer: {
                    Text("Create a token in HA: profile → Security → Long-lived access tokens. The URL is your hub's address on the LAN (or your Nabu Casa URL).")
                }

                Section {
                    Button {
                        connect()
                    } label: {
                        HStack {
                            Text(testing ? "Connecting…" : "Save & connect")
                            if testing { ProgressView() }
                            Spacer()
                        }
                    }
                    .disabled(testing || url.isEmpty || token.isEmpty)

                    if isEmbedded {
                        Button("Disconnect", role: .destructive) {
                            client.disconnect()
                            url = ""
                            token = ""
                            dismiss()
                        }
                    }
                }

                if let error {
                    Section {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "0.1.0")
                    LabeledContent("Backend", value: "Home Assistant REST API")
                }
            }
            .navigationTitle(isEmbedded ? "Settings" : "Connect")
            .toolbar {
                if isEmbedded {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { dismiss() }
                    }
                }
            }
            .onAppear {
                if let stored = TokenStore.load() {
                    url = stored.url
                    // token stays masked until the user types a new one; prefill for convenience
                    token = stored.token
                }
            }
        }
    }

    private func connect() {
        testing = true
        error = nil
        Task {
            switch await client.connect(urlString: url, token: token) {
            case .success:
                dismiss()
            case .failure(let err):
                error = err.localizedDescription
            }
            testing = false
        }
    }
}