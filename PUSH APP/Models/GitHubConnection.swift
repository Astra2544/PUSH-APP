import Foundation

struct GitHubConnection {
    var isConnected: Bool
    var username: String
    var token: String?

    static var disconnected: GitHubConnection {
        GitHubConnection(isConnected: false, username: "", token: nil)
    }
}

struct GitHubUser: Codable {
    let login: String
    let id: Int
    let avatarUrl: String?
    let name: String?

    enum CodingKeys: String, CodingKey {
        case login
        case id
        case avatarUrl = "avatar_url"
        case name
    }
}

struct GitHubError: Error, LocalizedError {
    let message: String
    let statusCode: Int?

    var errorDescription: String? {
        if let code = statusCode {
            return "\(message) (Status: \(code))"
        }
        return message
    }

    static let invalidToken = GitHubError(message: "Ungültiger Token", statusCode: 401)
    static let networkError = GitHubError(message: "Netzwerkfehler", statusCode: nil)
    static let rateLimitExceeded = GitHubError(message: "Rate Limit erreicht", statusCode: 403)
    static let notFound = GitHubError(message: "Nicht gefunden", statusCode: 404)
}