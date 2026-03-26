import Foundation

struct AuthConfiguration: Codable {
    var clientId: String
    var clientSecret: String
    var tenantId: String
    var scope: String

    static let defaultScope = "https://api.tforcefreight.com/.default"

    static var empty: AuthConfiguration {
        AuthConfiguration(clientId: "", clientSecret: "", tenantId: "", scope: defaultScope)
    }

    var tokenEndpoint: String {
        "https://login.microsoftonline.com/\(tenantId)/oauth2/v2.0/token"
    }

    var isConfigured: Bool {
        !clientId.isEmpty && !clientSecret.isEmpty && !tenantId.isEmpty
    }
}

struct TokenResponse: Decodable {
    let accessToken: String
    let expiresIn: Int
    let tokenType: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case expiresIn = "expires_in"
        case tokenType = "token_type"
    }
}
