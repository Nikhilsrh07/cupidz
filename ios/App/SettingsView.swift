import SwiftUI

struct SettingsView: View {
    @State private var backendURL = SharedSettings.value(for: .backendURL)
    @State private var apiToken = SharedSettings.value(for: .apiToken)
    @State private var includeContext = SharedSettings.value(for: .includeContext) == "true"
    @State private var statusMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Connect your reply service") {
                    TextField("HTTPS backend URL", text: $backendURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    SecureField("Backend access token", text: $apiToken)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Save settings", action: saveSettings)
                    if let statusMessage {
                        Text(statusMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Privacy") {
                    Toggle("Include nearby conversation text when I ask for ideas", isOn: $includeContext)
                    Text("When off, Cupidz sends no conversation text. When on, nearby text is sent only after you tap the ideas button. Suggestions are never sent automatically.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Enable the keyboard") {
                    Text("Open Settings → General → Keyboard → Keyboards → Add New Keyboard, choose Cupidz, then allow Full Access so the keyboard can connect to your reply service.")
                    Text("Use a trusted HTTPS backend. Your provider's AI key stays on that backend.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Cupidz")
        }
    }

    private func saveSettings() {
        let normalizedURL = backendURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
        guard let url = URL(string: normalizedURL),
              let scheme = url.scheme?.lowercased(),
              let host = url.host,
              scheme == "https" || (scheme == "http" && ["localhost", "127.0.0.1"].contains(host)) else {
            statusMessage = "Enter a valid HTTPS URL (HTTP is allowed only for localhost)."
            return
        }
        guard apiToken.count >= 32 else {
            statusMessage = "Enter the backend access token (at least 32 characters)."
            return
        }
        do {
            try SharedSettings.save([
                .backendURL: normalizedURL,
                .apiToken: apiToken,
                .includeContext: includeContext ? "true" : "false",
            ])
            statusMessage = "Settings saved."
        } catch {
            statusMessage = "Could not save settings: \(error.localizedDescription)"
        }
    }
}
