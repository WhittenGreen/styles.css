import Foundation

// MARK: - AuthService

@MainActor
final class AuthService: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var error: String?

    private var accessToken: String?
    private var tokenExpiry: Date?
    private var configuration: AuthConfiguration

    private let configKey = "auth_configuration"
    private let session: URLSession

    init() {
        self.session = URLSession.shared
        if let data = UserDefaults.standard.data(forKey: configKey),
           let config = try? JSONDecoder().decode(AuthConfiguration.self, from: data) {
            self.configuration = config
        } else {
            self.configuration = .empty
        }
    }

    // MARK: - Configuration

    func saveConfiguration(_ config: AuthConfiguration) {
        self.configuration = config
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: configKey)
        }
        // Invalidate any cached token when credentials change
        accessToken = nil
        tokenExpiry = nil
        isAuthenticated = false
    }

    func loadConfiguration() -> AuthConfiguration {
        configuration
    }

    // MARK: - Token Management

    func getValidToken() async throws -> String {
        if let token = accessToken, let expiry = tokenExpiry, expiry > Date().addingTimeInterval(60) {
            return token
        }
        return try await fetchNewToken()
    }

    private func fetchNewToken() async throws -> String {
        guard configuration.isConfigured else {
            throw AuthError.notConfigured
        }

        guard let url = URL(string: configuration.tokenEndpoint) else {
            throw AuthError.invalidConfiguration("Invalid token endpoint URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "grant_type=client_credentials",
            "client_id=\(configuration.clientId.urlEncoded)",
            "client_secret=\(configuration.clientSecret.urlEncoded)",
            "scope=\(configuration.scope.urlEncoded)"
        ].joined(separator: "&")

        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.networkError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            let bodyString = String(data: data, encoding: .utf8) ?? "No body"
            throw AuthError.tokenFetchFailed("HTTP \(httpResponse.statusCode): \(bodyString)")
        }

        let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
        accessToken = tokenResponse.accessToken
        tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn))
        isAuthenticated = true
        error = nil
        return tokenResponse.accessToken
    }

    func validateAndConnect() async {
        do {
            _ = try await fetchNewToken()
        } catch let authError as AuthError {
            isAuthenticated = false
            error = authError.localizedDescription
        } catch {
            isAuthenticated = false
            self.error = error.localizedDescription
        }
    }

    func signOut() {
        accessToken = nil
        tokenExpiry = nil
        isAuthenticated = false
    }
}

// MARK: - AuthError

enum AuthError: LocalizedError {
    case notConfigured
    case invalidConfiguration(String)
    case tokenFetchFailed(String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "API credentials are not configured. Please go to Settings."
        case .invalidConfiguration(let msg):
            return "Invalid configuration: \(msg)"
        case .tokenFetchFailed(let msg):
            return "Failed to obtain access token: \(msg)"
        case .networkError(let msg):
            return "Network error: \(msg)"
        }
    }
}

// MARK: - String Helper

private extension String {
    var urlEncoded: String {
        addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? self
    }
}
