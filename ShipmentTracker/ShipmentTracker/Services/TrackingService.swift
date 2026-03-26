import Foundation

// MARK: - TrackingService

@MainActor
final class TrackingService: ObservableObject {
    @Published var savedShipments: [SavedShipment] = []
    @Published var isLoading = false
    @Published var error: String?

    private let authService: AuthService
    private let baseURL = "https://api.tforcefreight.com/tracking/v1"
    private let savedShipmentsKey = "saved_shipments"
    private let session: URLSession

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    init(authService: AuthService) {
        self.authService = authService
        self.session = URLSession.shared
        loadSavedShipments()
    }

    // MARK: - Single Shipment Tracking

    func trackShipment(proNumber: String) async throws -> Shipment {
        let token = try await authService.getValidToken()
        let cleanPRO = proNumber.trimmingCharacters(in: .whitespaces)

        guard let url = URL(string: "\(baseURL)/shipments/\(cleanPRO)") else {
            throw TrackingError.invalidRequest("Invalid PRO number format")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)
        return try decoder.decode(Shipment.self, from: data)
    }

    // MARK: - Bulk Tracking

    func trackShipments(proNumbers: [String]) async throws -> BulkTrackingResponse {
        let token = try await authService.getValidToken()

        guard let url = URL(string: "\(baseURL)/shipments") else {
            throw TrackingError.invalidRequest("Invalid URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let body = BulkTrackingRequest(proNumbers: proNumbers)
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)
        return try decoder.decode(BulkTrackingResponse.self, from: data)
    }

    // MARK: - Search by Reference

    func searchByReference(
        referenceNumber: String,
        referenceType: ReferenceSearchRequest.ReferenceType? = nil,
        pickupDateStart: String? = nil,
        pickupDateEnd: String? = nil
    ) async throws -> [Shipment] {
        let token = try await authService.getValidToken()

        guard let url = URL(string: "\(baseURL)/shipments/search") else {
            throw TrackingError.invalidRequest("Invalid URL")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let body = ReferenceSearchRequest(
            referenceNumber: referenceNumber,
            referenceType: referenceType,
            pickupDateStart: pickupDateStart,
            pickupDateEnd: pickupDateEnd
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        try validateResponse(response, data: data)
        return try decoder.decode([Shipment].self, from: data)
    }

    // MARK: - Saved Shipments (local)

    func saveShipment(proNumber: String, nickname: String? = nil) {
        guard !savedShipments.contains(where: { $0.proNumber == proNumber }) else { return }
        let saved = SavedShipment(proNumber: proNumber, nickname: nickname)
        savedShipments.append(saved)
        persistSavedShipments()
    }

    func removeSavedShipment(_ shipment: SavedShipment) {
        savedShipments.removeAll { $0.id == shipment.id }
        persistSavedShipments()
    }

    func updateNickname(for shipment: SavedShipment, nickname: String) {
        if let index = savedShipments.firstIndex(where: { $0.id == shipment.id }) {
            savedShipments[index].nickname = nickname.isEmpty ? nil : nickname
            persistSavedShipments()
        }
    }

    func refreshAllSaved() async {
        guard !savedShipments.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }

        let proNumbers = savedShipments.map { $0.proNumber }
        do {
            let result = try await trackShipments(proNumbers: proNumbers)
            for shipment in result.shipments {
                if let index = savedShipments.firstIndex(where: { $0.proNumber == shipment.proNumber }) {
                    savedShipments[index].cachedShipment = shipment
                    savedShipments[index].lastUpdated = Date()
                }
            }
            persistSavedShipments()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Persistence

    private func loadSavedShipments() {
        guard let data = UserDefaults.standard.data(forKey: savedShipmentsKey),
              let shipments = try? JSONDecoder().decode([SavedShipment].self, from: data)
        else { return }
        savedShipments = shipments
    }

    private func persistSavedShipments() {
        if let data = try? JSONEncoder().encode(savedShipments) {
            UserDefaults.standard.set(data, forKey: savedShipmentsKey)
        }
    }

    // MARK: - Response Validation

    private func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw TrackingError.networkError("Invalid response type")
        }

        switch http.statusCode {
        case 200...299:
            return
        case 401:
            throw TrackingError.unauthorized
        case 404:
            throw TrackingError.notFound
        case 429:
            throw TrackingError.rateLimited
        default:
            let message = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw TrackingError.apiError(http.statusCode, message)
        }
    }
}

// MARK: - TrackingError

enum TrackingError: LocalizedError {
    case invalidRequest(String)
    case unauthorized
    case notFound
    case rateLimited
    case apiError(Int, String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidRequest(let msg):
            return "Invalid request: \(msg)"
        case .unauthorized:
            return "Unauthorized. Please check your API credentials in Settings."
        case .notFound:
            return "Shipment not found. Please verify the PRO number."
        case .rateLimited:
            return "Too many requests. Please wait 60 seconds and try again."
        case .apiError(let code, let msg):
            return "API error \(code): \(msg)"
        case .networkError(let msg):
            return "Network error: \(msg)"
        }
    }
}
