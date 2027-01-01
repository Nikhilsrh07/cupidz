import SwiftUI

struct SettingsView: View {
    @State private var backendURL = SharedSettings.value(for: .backendURL)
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
                    Button("Save settings", action: saveSettings)
                    Text("No access token is needed. AI provider credentials stay on the backend.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
                    Text("Cupidz never reads nearby conversation text. It reads the latest screenshot on this phone, shows the extracted text for confirmation, and sends only that text when you tap “Get ideas”. The screenshot image itself is never sent. Suggestions are never sent automatically.")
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
        do {
            try SharedSettings.save([
                .backendURL: normalizedURL,
            ])
            saveLength()
            statusMessage = "Settings saved."
        } catch {
            statusMessage = "Could not save settings: \(error.localizedDescription)"
        }
    }
}
