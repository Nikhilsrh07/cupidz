import SwiftUI

struct AboutMeView: View {
    @State private var aboutMe: AboutMe = SharedSettings.loadAboutMe()
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("A few true details help Cupidz sound like you. They are woven into suggestions only when relevant, and sent to your backend only when you tap “Get ideas”.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Section("Basics") {
                    TextField("Name", text: $aboutMe.name)
                    TextField("Occupation", text: $aboutMe.occupation)
                    TextField("Location", text: $aboutMe.location)
                }
                Section("Interests") {
                    TextField("e.g. hiking, film photography, coffee", text: $aboutMe.interests, axis: .vertical)
                        .lineLimit(2...4)
                }
                Section("Anything else") {
                    TextEditor(text: $aboutMe.details)
                        .frame(minHeight: 100)
                    Text("Hobbies, a fun fact, what you're looking for — anything you'd happily mention yourself.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button("Save About Me", action: save)
                    if let savedMessage {
                        Text(savedMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("About Me")
            .onAppear { aboutMe = SharedSettings.loadAboutMe() }
        }
    }

    private func save() {
        var trimmed = aboutMe
        trimmed.name = String(trimmed.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        trimmed.occupation = String(trimmed.occupation.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        trimmed.location = String(trimmed.location.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        trimmed.interests = String(trimmed.interests.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
        trimmed.details = String(trimmed.details.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        aboutMe = trimmed
        SharedSettings.saveAboutMe(trimmed)
        savedMessage = "Saved. The keyboard will use these details from now on."
    }
}
