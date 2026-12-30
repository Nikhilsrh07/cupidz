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

private struct ReplyRequest: Encodable {
    let context: String
    let tone: String
}

private struct ReplyResponse: Decodable {
    let replies: [String]?
    let error: String?
}

enum ReplyService {
    static func generate(tone: String, context: String) async throws -> [String] {
        let baseURL = SharedSettings.value(for: .backendURL)
        let token = SharedSettings.value(for: .apiToken)
        guard !baseURL.isEmpty, !token.isEmpty else {
            throw ReplyServiceError.missingSettings
        }
        guard let url = URL(string: "\(baseURL)/api/replies") else {
            throw ReplyServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(ReplyRequest(context: context, tone: tone))

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ReplyServiceError.invalidResponse
        }
        let payload = try JSONDecoder().decode(ReplyResponse.self, from: data)
        guard (200..<300).contains(httpResponse.statusCode), let replies = payload.replies else {
            throw ReplyServiceError.serverMessage(payload.error ?? "The reply service could not generate suggestions.")
        }
        return replies
    }
}
