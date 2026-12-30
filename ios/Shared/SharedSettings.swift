import Foundation

enum SharedSetting: String {
    case backendURL
    case apiToken
    case includeContext
}

enum SharedSettings {
    private static let appGroupID = "group.com.nikhilsrh07.cupidz"

    static func value(for setting: SharedSetting) -> String {
        UserDefaults(suiteName: appGroupID)?.string(forKey: setting.rawValue) ?? ""
    }

    static func save(_ values: [SharedSetting: String]) throws {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            throw SettingsError.appGroupUnavailable
        }
        values.forEach { defaults.set($0.value, forKey: $0.key.rawValue) }
    }
}

private enum SettingsError: LocalizedError {
    case appGroupUnavailable

    var errorDescription: String? {
        "The Cupidz shared settings group is unavailable. Check the app's signing setup."
    }
}
