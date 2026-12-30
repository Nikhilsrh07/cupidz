import Foundation

enum ReplyServiceError: LocalizedError {
    case missingSettings
    case invalidURL
    case invalidResponse
    case serverMessage(String)

    var errorDescription: String? {
        switch self {
        case .missingSettings:
            return "Open Cupidz and save your backend URL and access token first."
        case .invalidURL:
            return "The saved backend URL is invalid."
        case .invalidResponse:
            return "The backend returned an unexpected response."
        case .serverMessage(let message):
            return message
        }
    }
}

private struct ApproachPayload: Encodable {
    let name: String
    let instructions: String
    let flirtiness: Int
    let humor: Int
    let formality: Int
}

private struct AboutMePayload: Encodable {
    let name: String
    let occupation: String
    let location: String
    let interests: String
    let details: String
}

private struct ReplyRequest: Encodable {
    let context: String
    let tone: String?
    let mode: String
    let approach: ApproachPayload?
    let aboutMe: AboutMePayload?
    let minLength: Int
    let maxLength: Int
}

private struct ReplyResponse: Decodable {
    let replies: [String]?
    let error: String?
}

enum ReplyService {
    private static let legacyTones: Set<String> = ["Playful", "Warm", "Confident", "Witty"]

    static func generate(
        mode: ReplyMode,
        approach: Approach?,
        aboutMe: AboutMe,
        length: ReplyLengthSettings,
        context: String
    ) async throws -> [String] {
        let baseURL = SharedSettings.value(for: .backendURL)
        let token = SharedSettings.value(for: .apiToken)
        guard !baseURL.isEmpty, !token.isEmpty else {
            throw ReplyServiceError.missingSettings
        }
        guard let url = URL(string: "\(baseURL)/api/replies") else {
            throw ReplyServiceError.invalidURL
        }

        let clamped = length.clamped
        let payload = ReplyRequest(
            context: String(context.prefix(4000)),
            tone: approach.flatMap { legacyTones.contains($0.name) ? $0.name : nil },
            mode: mode.rawValue,
            approach: approach.map {
                ApproachPayload(
                    name: $0.name,
                    instructions: $0.instructions,
                    flirtiness: $0.flirtiness,
                    humor: $0.humor,
                    formality: $0.formality
                )
            },
            aboutMe: aboutMe.isEmpty ? nil : AboutMePayload(
                name: aboutMe.name,
                occupation: aboutMe.occupation,
                location: aboutMe.location,
                interests: aboutMe.interests,
                details: aboutMe.details
            ),
            minLength: clamped.minLength,
            maxLength: clamped.maxLength
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ReplyServiceError.invalidResponse
        }
        let decoded = try JSONDecoder().decode(ReplyResponse.self, from: data)
        guard (200..<300).contains(httpResponse.statusCode), let replies = decoded.replies else {
            throw ReplyServiceError.serverMessage(
                decoded.error ?? "The reply service could not generate suggestions."
            )
        }
        return replies
    }
}
