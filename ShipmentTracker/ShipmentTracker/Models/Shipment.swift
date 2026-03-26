import Foundation

// MARK: - Shipment

struct Shipment: Identifiable, Codable, Hashable {
    let id: String
    let proNumber: String
    let status: ShipmentStatus
    let statusDescription: String
    let serviceType: String?
    let origin: Address?
    let destination: Address?
    let estimatedDelivery: Date?
    let actualDelivery: Date?
    let pickupDate: Date?
    let weight: Double?
    let pieces: Int?
    let referenceNumbers: [String]?
    let events: [TrackingEvent]?

    enum CodingKeys: String, CodingKey {
        case id
        case proNumber = "proNumber"
        case status
        case statusDescription = "statusDescription"
        case serviceType = "serviceType"
        case origin
        case destination
        case estimatedDelivery = "estimatedDeliveryDate"
        case actualDelivery = "actualDeliveryDate"
        case pickupDate = "pickupDate"
        case weight
        case pieces
        case referenceNumbers = "referenceNumbers"
        case events = "trackingEvents"
    }

    var displayStatus: String { statusDescription.isEmpty ? status.rawValue : statusDescription }
}

// MARK: - ShipmentStatus

enum ShipmentStatus: String, Codable, CaseIterable {
    case inTransit = "IN_TRANSIT"
    case outForDelivery = "OUT_FOR_DELIVERY"
    case delivered = "DELIVERED"
    case exception = "EXCEPTION"
    case pickup = "PICKUP"
    case unknown = "UNKNOWN"

    var label: String {
        switch self {
        case .inTransit: return "In Transit"
        case .outForDelivery: return "Out for Delivery"
        case .delivered: return "Delivered"
        case .exception: return "Exception"
        case .pickup: return "Picked Up"
        case .unknown: return "Unknown"
        }
    }

    var systemImage: String {
        switch self {
        case .inTransit: return "shippingbox.fill"
        case .outForDelivery: return "truck.box.fill"
        case .delivered: return "checkmark.circle.fill"
        case .exception: return "exclamationmark.triangle.fill"
        case .pickup: return "arrow.up.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }

    var color: String {
        switch self {
        case .inTransit: return "blue"
        case .outForDelivery: return "orange"
        case .delivered: return "green"
        case .exception: return "red"
        case .pickup: return "purple"
        case .unknown: return "gray"
        }
    }
}

// MARK: - Address

struct Address: Codable, Hashable {
    let city: String?
    let state: String?
    let zip: String?
    let country: String?

    var formatted: String {
        let parts = [city, state, zip].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.joined(separator: ", ")
    }
}

// MARK: - TrackingEvent

struct TrackingEvent: Identifiable, Codable, Hashable {
    let id: String
    let timestamp: Date
    let description: String
    let location: Address?
    let statusCode: String?

    enum CodingKeys: String, CodingKey {
        case id
        case timestamp = "eventTimestamp"
        case description = "eventDescription"
        case location
        case statusCode = "statusCode"
    }
}

// MARK: - Bulk Tracking

struct BulkTrackingRequest: Encodable {
    let proNumbers: [String]

    enum CodingKeys: String, CodingKey {
        case proNumbers = "proNumbers"
    }
}

struct BulkTrackingResponse: Decodable {
    let shipments: [Shipment]
    let errors: [TrackingError]?
}

struct TrackingError: Decodable, Identifiable {
    let id: String
    let proNumber: String
    let message: String

    enum CodingKeys: String, CodingKey {
        case id
        case proNumber
        case message
    }
}

// MARK: - Search by Reference

struct ReferenceSearchRequest: Encodable {
    let referenceNumber: String
    let referenceType: ReferenceType?
    let pickupDateStart: String?
    let pickupDateEnd: String?

    enum ReferenceType: String, Encodable {
        case purchaseOrder = "PO"
        case bolNumber = "BOL"
        case shipperReference = "SHIPPER_REF"
    }

    enum CodingKeys: String, CodingKey {
        case referenceNumber
        case referenceType
        case pickupDateStart
        case pickupDateEnd
    }
}

// MARK: - Saved Shipment (local persistence)

struct SavedShipment: Identifiable, Codable {
    let id: String
    var proNumber: String
    var nickname: String?
    var lastUpdated: Date
    var cachedShipment: Shipment?

    init(proNumber: String, nickname: String? = nil) {
        self.id = UUID().uuidString
        self.proNumber = proNumber
        self.nickname = nickname
        self.lastUpdated = Date()
        self.cachedShipment = nil
    }

    var displayName: String { nickname ?? proNumber }
}
