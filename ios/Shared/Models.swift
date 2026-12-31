import Foundation

enum ReplyMode: String, Codable, CaseIterable, Identifiable {
    case opener
    case reply

    var id: String { rawValue }
    var label: String { self == .opener ? "Opener" : "Reply" }
}

/// A named, reusable style the keyboard can switch between. Array order in
/// storage is the display order in both the app and the keyboard.
struct Approach: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var instructions: String
    var flirtiness: Int
    var humor: Int
    var formality: Int
    var isEnabled: Bool

    init(
        id: UUID = UUID(),
        name: String,
        instructions: String = "",
        flirtiness: Int = 5,
        humor: Int = 5,
        formality: Int = 3,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.instructions = instructions
        self.flirtiness = flirtiness
        self.humor = humor
        self.formality = formality
        self.isEnabled = isEnabled
    }

    static let defaults: [Approach] = [
        Approach(
            id: UUID(uuidString: "C001D001-0000-4000-8000-000000000000") ?? UUID(),
            name: "Friendly",
            instructions: "Warm and easygoing. Keep it short and make her laugh.",
            flirtiness: 5, humor: 7, formality: 3
        ),
        Approach(
            id: UUID(uuidString: "C001D001-0000-4000-8000-000000000001") ?? UUID(),
            name: "Playful",
            instructions: "Light teasing and wordplay. Keep it upbeat and easy to answer.",
            flirtiness: 6, humor: 8, formality: 2
        ),
        Approach(
            id: UUID(uuidString: "C001D001-0000-4000-8000-000000000002") ?? UUID(),
            name: "Warm",
            instructions: "Kind, sincere, and curious. Notice small details and ask gentle questions.",
            flirtiness: 4, humor: 4, formality: 4
        ),
        Approach(
            id: UUID(uuidString: "C001D001-0000-4000-8000-000000000003") ?? UUID(),
            name: "Confident",
            instructions: "Direct and self-assured without being pushy. Short, clear, relaxed.",
            flirtiness: 7, humor: 5, formality: 4
        ),
        Approach(
            id: UUID(uuidString: "C001D001-0000-4000-8000-000000000004") ?? UUID(),
            name: "Witty",
            instructions: "Clever one-liners and callbacks to something in their profile or message.",
            flirtiness: 6, humor: 9, formality: 3
        ),
    ]
}

/// Personal details woven into suggestions only when relevant.
struct AboutMe: Codable, Equatable {
    var name: String = ""
    var occupation: String = ""
    var location: String = ""
    var interests: String = ""
    var details: String = ""

    var isEmpty: Bool {
        [name, occupation, location, interests, details]
            .allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

struct ReplyLengthSettings: Codable, Equatable {
    var minLength: Int = 30
    var maxLength: Int = 180

    var clamped: ReplyLengthSettings {
        let minValue = min(max(minLength, 1), 500)
        let maxValue = min(max(maxLength, 10), 500)
        return ReplyLengthSettings(
            minLength: min(minValue, maxValue),
            maxLength: max(minValue, maxValue)
        )
    }
}

/// Local-only activity counters. No conversation text is ever recorded.
struct ActivityStats: Codable, Equatable {
    var totalGenerations: Int = 0
    var totalInsertions: Int = 0
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    /// yyyy-MM-dd in the user's local calendar.
    var lastActiveDay: String = ""
    var generationsByDay: [String: Int] = [:]

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    mutating func recordGeneration(on date: Date = Date(), calendar: Calendar = .current) {
        totalGenerations += 1
        let today = Self.dayKey(for: date, calendar: calendar)
        generationsByDay[today, default: 0] += 1
        // Keep roughly the last 90 days of per-day counts.
        if generationsByDay.count > 90 {
            for key in generationsByDay.keys.sorted().prefix(generationsByDay.count - 90) {
                generationsByDay.removeValue(forKey: key)
            }
        }
        updateStreak(today: today, date: date, calendar: calendar)
    }

    mutating func recordInsertion(on date: Date = Date(), calendar: Calendar = .current) {
        totalInsertions += 1
        updateStreak(today: Self.dayKey(for: date, calendar: calendar), date: date, calendar: calendar)
    }

    private mutating func updateStreak(today: String, date: Date, calendar: Calendar) {
        if lastActiveDay == today {
            currentStreak = max(currentStreak, 1)
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: date),
                  lastActiveDay == Self.dayKey(for: yesterday, calendar: calendar) {
            currentStreak += 1
        } else {
            currentStreak = 1
        }
        lastActiveDay = today
        longestStreak = max(longestStreak, currentStreak)
    }

    /// Streak as it should display today (0 if the last active day is stale).
    func displayedStreak(on date: Date = Date(), calendar: Calendar = .current) -> Int {
        let today = Self.dayKey(for: date, calendar: calendar)
        if lastActiveDay == today { return currentStreak }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: date),
           lastActiveDay == Self.dayKey(for: yesterday, calendar: calendar) {
            return currentStreak
        }
        return 0
    }
}
