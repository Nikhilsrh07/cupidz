import Foundation

enum SharedSetting: String {
    case backendURL
    case apiToken
    case includeContext
    case approachesJSON
    case aboutMeJSON
    case replyLengthJSON
    case activityJSON
    case selectedApproachID
    case hasCompletedOnboarding
}

/// All state shared between the containing app and the keyboard extension,
/// stored as JSON in the app-group UserDefaults suite.
enum SharedSettings {
    static let appGroupID = "group.com.nikhilsrh07.cupidz"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    // MARK: - Simple string settings (backend connection)

    /// Non-secret defaults baked into the app so it works out of the box.
    /// Secrets (access token, AI provider key) are never hardcoded.
    static let defaultBackendURL = "https://cupidz.vercel.app"

    static func value(for setting: SharedSetting) -> String {
        let saved = defaults?.string(forKey: setting.rawValue) ?? ""
        if setting == .backendURL, saved.isEmpty {
            return defaultBackendURL
        }
        return saved
    }

    static func save(_ values: [SharedSetting: String]) throws {
        guard let defaults else { throw SettingsError.appGroupUnavailable }
        values.forEach { defaults.set($0.value, forKey: $0.key.rawValue) }
    }

    static var isBackendConfigured: Bool {
        !value(for: .backendURL).isEmpty && value(for: .apiToken).count >= 32
    }

    static var includeNearbyContext: Bool {
        value(for: .includeContext) == "true"
    }

    // MARK: - Codable JSON settings

    private static func load<T: Decodable>(_ type: T.Type, for setting: SharedSetting) -> T? {
        guard let data = defaults?.data(forKey: setting.rawValue) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func store<T: Encodable>(_ value: T, for setting: SharedSetting) {
        guard let defaults, let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: setting.rawValue)
    }

    // MARK: Approaches

    static func loadApproaches() -> [Approach] {
        if let saved = load([Approach].self, for: .approachesJSON), !saved.isEmpty {
            return saved
        }
        store(Approach.defaults, for: .approachesJSON)
        return Approach.defaults
    }

    static func saveApproaches(_ approaches: [Approach]) {
        store(approaches, for: .approachesJSON)
    }

    static var selectedApproachID: UUID? {
        get { UUID(uuidString: value(for: .selectedApproachID)) }
        set {
            guard let defaults else { return }
            defaults.set(newValue?.uuidString ?? "", forKey: SharedSetting.selectedApproachID.rawValue)
        }
    }

    /// The approach the keyboard should use: the selected one if it is still
    /// enabled, otherwise the first enabled approach.
    static func activeApproach() -> Approach? {
        let enabled = loadApproaches().filter(\.isEnabled)
        if let selected = selectedApproachID,
           let match = enabled.first(where: { $0.id == selected }) {
            return match
        }
        return enabled.first
    }

    // MARK: About Me

    static func loadAboutMe() -> AboutMe {
        load(AboutMe.self, for: .aboutMeJSON) ?? AboutMe()
    }

    static func saveAboutMe(_ aboutMe: AboutMe) {
        store(aboutMe, for: .aboutMeJSON)
    }

    // MARK: Reply length

    static func loadReplyLength() -> ReplyLengthSettings {
        (load(ReplyLengthSettings.self, for: .replyLengthJSON) ?? ReplyLengthSettings()).clamped
    }

    static func saveReplyLength(_ settings: ReplyLengthSettings) {
        store(settings.clamped, for: .replyLengthJSON)
    }

    // MARK: Activity / streak

    static func loadActivity() -> ActivityStats {
        load(ActivityStats.self, for: .activityJSON) ?? ActivityStats()
    }

    static func saveActivity(_ stats: ActivityStats) {
        store(stats, for: .activityJSON)
    }

    static func recordGeneration() {
        var stats = loadActivity()
        stats.recordGeneration()
        saveActivity(stats)
    }

    static func recordInsertion() {
        var stats = loadActivity()
        stats.recordInsertion()
        saveActivity(stats)
    }

    // MARK: Onboarding

    static var hasCompletedOnboarding: Bool {
        get { value(for: .hasCompletedOnboarding) == "true" }
        set {
            guard let defaults else { return }
            defaults.set(newValue ? "true" : "false", forKey: SharedSetting.hasCompletedOnboarding.rawValue)
        }
    }
}

private enum SettingsError: LocalizedError {
    case appGroupUnavailable

    var errorDescription: String? {
        "The Cupidz shared settings group is unavailable. Check the app's signing setup."
    }
}
