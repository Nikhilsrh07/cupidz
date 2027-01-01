import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }
            ApproachesView()
                .tabItem { Label("Approaches", systemImage: "wand.and.stars") }
            AboutMeView()
                .tabItem { Label("About Me", systemImage: "person.crop.circle") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}

struct HomeView: View {
    @State private var activity = SharedSettings.loadActivity()
    @State private var backendConfigured = SharedSettings.isBackendConfigured
    @State private var approachCount = SharedSettings.loadApproaches().filter(\.isEnabled).count
    @State private var aboutMeFilled = !SharedSettings.loadAboutMe().isEmpty
    @State private var onboardingDone = SharedSettings.hasCompletedOnboarding

    var body: some View {
        NavigationStack {
            List {
                if !onboardingDone {
                    Section("Welcome to Cupidz") {
                        Text("Cupidz is a keyboard that drafts playful openers and replies from text in your screenshot. Set it up once, then use it inside any dating or messaging app.")
                            .font(.subheadline)
                        setupStep(1, "Connect your reply service", "In Settings, save your backend URL. No access token is needed.")
                        setupStep(2, "Add the keyboard", "iPhone Settings → General → Keyboard → Keyboards → Add New Keyboard → Cupidz.")
                        setupStep(3, "Allow Full Access", "Tap Cupidz in that list and turn on Allow Full Access so it can reach your backend and read your latest screenshot when you ask.")
                        setupStep(4, "Make it yours", "Pick an approach, add a few About Me details, and set your reply length.")
                        setupStep(5, "Use it anywhere", "Screenshot a profile or chat, switch to the Cupidz keyboard, tap “Use latest screenshot”, confirm the text it found, then tap “Get ideas” and tap a suggestion to insert it.")
                        Button("I've finished setup") {
                            SharedSettings.hasCompletedOnboarding = true
                            onboardingDone = true
                        }
                    }
                }

                Section("Your streak") {
                    HStack(spacing: 16) {
                        stat(value: "\(activity.displayedStreak())", label: "day streak")
                        stat(value: "\(activity.longestStreak)", label: "best streak")
                        stat(value: "\(activity.totalGenerations)", label: "idea batches")
                        stat(value: "\(activity.totalInsertions)", label: "inserted")
                    }
                    .padding(.vertical, 4)
                    Text("Activity is counted on this phone only. No conversation text is recorded.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Setup checklist") {
                    checklistRow(done: backendConfigured, title: "Reply service connected")
                    checklistRow(done: approachCount > 0, title: "At least one approach enabled (\(approachCount) on)")
                    checklistRow(done: aboutMeFilled, title: "About Me details added")
                    checklistRow(done: onboardingDone, title: "Keyboard setup guide finished")
                }

                Section("How screenshot ideas work") {
                    Text("Cupidz never reads nearby conversation text. Tap “Use latest screenshot” to read a screenshot on this phone, confirm the extracted text, then tap “Get ideas”. Only the confirmed screenshot text is sent to your backend — never the image.")
                        .font(.subheadline)
                    if onboardingDone {
                        Button("Show setup guide again") {
                            SharedSettings.hasCompletedOnboarding = false
                            onboardingDone = false
                        }
                    }
                }
            }
            .navigationTitle("Cupidz")
            .onAppear(perform: refresh)
        }
    }

    private func refresh() {
        activity = SharedSettings.loadActivity()
        backendConfigured = SharedSettings.isBackendConfigured
        approachCount = SharedSettings.loadApproaches().filter(\.isEnabled).count
        aboutMeFilled = !SharedSettings.loadAboutMe().isEmpty
        onboardingDone = SharedSettings.hasCompletedOnboarding
    }

    private func setupStep(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .frame(width: 22, height: 22)
                .background(Color.accentColor.opacity(0.18), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func checklistRow(done: Bool, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(done ? Color.green : Color.secondary)
            Text(title)
        }
    }

    private func stat(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.bold))
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
