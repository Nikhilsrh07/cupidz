import SwiftUI

struct SettingsView: View {
    @State private var backendURL = SharedSettings.value(for: .backendURL)
    @State private var apiToken = SharedSettings.value(for: .apiToken)
    @State private var includeContext = SharedSettings.includeNearbyContext
    @State private var length = SharedSettings.loadReplyLength()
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

                Section("Reply length") {
                    Stepper("Minimum: \(length.minLength) characters", value: $length.minLength, in: 1...500, step: 5)
                        .onChange(of: length.minLength) { _ in saveLength() }
                    Stepper("Maximum: \(length.maxLength) characters", value: $length.maxLength, in: 10...500, step: 10)
                        .onChange(of: length.maxLength) { _ in saveLength() }
                    Text("Suggestions are kept inside this range. Shorter feels snappier; longer leaves room for a question.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Privacy") {
                    Toggle("Include nearby conversation text when I ask for ideas", isOn: $includeContext)
                        .onChange(of: includeContext) { newValue in
                            try? SharedSettings.save([.includeContext: newValue ? "true" : "false"])
                        }
                    Text("When off, Cupidz sends no nearby text. Screenshot text is separate: it is read on this phone, shown to you for confirmation, and sent only when you tap “Get ideas”. The screenshot image itself is never sent. Suggestions are never sent automatically.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Enable the keyboard") {
                    Text("Open Settings → General → Keyboard → Keyboards → Add New Keyboard, choose Cupidz, then allow Full Access so the keyboard can connect to your reply service and read your latest screenshot when you ask.")
                    Text("iOS will also ask for Photos access the first time you use the screenshot feature. Use a trusted HTTPS backend; your provider's AI key stays on that backend.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                backendURL = SharedSettings.value(for: .backendURL)
                apiToken = SharedSettings.value(for: .apiToken)
                includeContext = SharedSettings.includeNearbyContext
                length = SharedSettings.loadReplyLength()
            }
        }
    }

    private func saveLength() {
        if length.minLength > length.maxLength {
            length.maxLength = length.minLength
        }
        length = length.clamped
        SharedSettings.saveReplyLength(length)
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
            saveLength()
            statusMessage = "Settings saved."
        } catch {
            statusMessage = "Could not save settings: \(error.localizedDescription)"
        }
    }
}
