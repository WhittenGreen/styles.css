import SwiftUI

struct ShipmentDetailView: View {
    let shipment: Shipment
    @EnvironmentObject var trackingService: TrackingService
    @State private var showingSaveSheet = false
    @State private var nickname = ""
    @State private var isSaved = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                statusHeader
                shipmentInfoCard
                routeCard
                if let events = shipment.events, !events.isEmpty {
                    trackingHistoryCard(events: events)
                }
            }
            .padding()
        }
        .navigationTitle("PRO \(shipment.proNumber)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if isSaved {
                        if let saved = trackingService.savedShipments.first(where: { $0.proNumber == shipment.proNumber }) {
                            trackingService.removeSavedShipment(saved)
                            isSaved = false
                        }
                    } else {
                        showingSaveSheet = true
                    }
                } label: {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                }
            }
        }
        .sheet(isPresented: $showingSaveSheet) {
            saveSheet
        }
        .onAppear {
            isSaved = trackingService.savedShipments.contains { $0.proNumber == shipment.proNumber }
        }
    }

    // MARK: - Status Header

    private var statusHeader: some View {
        HStack(spacing: 16) {
            StatusIcon(status: shipment.status)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text(shipment.status.label)
                    .font(.title2.bold())
                Text(shipment.displayStatus)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }

    // MARK: - Shipment Info Card

    private var shipmentInfoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardHeader("Shipment Details", systemImage: "doc.text.fill")
            Divider()
            infoRow("PRO Number", value: shipment.proNumber)
            if let service = shipment.serviceType {
                infoRow("Service", value: service)
            }
            if let weight = shipment.weight {
                infoRow("Weight", value: String(format: "%.1f lbs", weight))
            }
            if let pieces = shipment.pieces {
                infoRow("Pieces", value: "\(pieces)")
            }
            if let pickup = shipment.pickupDate {
                infoRow("Pickup Date", value: pickup.formatted(date: .abbreviated, time: .shortened))
            }
            if let eta = shipment.estimatedDelivery {
                infoRow("Est. Delivery", value: eta.formatted(date: .abbreviated, time: .omitted))
            }
            if let delivered = shipment.actualDelivery {
                infoRow("Delivered", value: delivered.formatted(date: .abbreviated, time: .shortened))
            }
            if let refs = shipment.referenceNumbers, !refs.isEmpty {
                infoRow("References", value: refs.joined(separator: ", "))
            }
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }

    // MARK: - Route Card

    private var routeCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardHeader("Route", systemImage: "map.fill")
            Divider()
            HStack(alignment: .top, spacing: 0) {
                VStack(spacing: 0) {
                    Circle()
                        .fill(.blue)
                        .frame(width: 12, height: 12)
                    Rectangle()
                        .fill(.secondary.opacity(0.3))
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                    Circle()
                        .fill(.green)
                        .frame(width: 12, height: 12)
                }
                .padding(.leading, 16)
                .padding(.vertical, 16)

                VStack(alignment: .leading, spacing: 0) {
                    if let origin = shipment.origin {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Origin").font(.caption).foregroundStyle(.secondary)
                            Text(origin.formatted).font(.subheadline.bold())
                            if let zip = origin.zip {
                                Text(zip).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .padding(16)
                    }
                    if let dest = shipment.destination {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Destination").font(.caption).foregroundStyle(.secondary)
                            Text(dest.formatted).font(.subheadline.bold())
                            if let zip = dest.zip {
                                Text(zip).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .padding(16)
                    }
                }
            }
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }

    // MARK: - Tracking History

    private func trackingHistoryCard(events: [TrackingEvent]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            cardHeader("Tracking History", systemImage: "clock.fill")
            Divider()
            ForEach(events.sorted(by: { $0.timestamp > $1.timestamp })) { event in
                TrackingEventRow(event: event)
                if event.id != events.sorted(by: { $0.timestamp > $1.timestamp }).last?.id {
                    Divider().padding(.leading, 52)
                }
            }
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }

    // MARK: - Save Sheet

    private var saveSheet: some View {
        NavigationStack {
            Form {
                Section("Save Shipment") {
                    LabeledContent("PRO Number") {
                        Text(shipment.proNumber)
                            .foregroundStyle(.secondary)
                    }
                    TextField("Nickname (optional)", text: $nickname)
                }
            }
            .navigationTitle("Save Shipment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingSaveSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        trackingService.saveShipment(
                            proNumber: shipment.proNumber,
                            nickname: nickname.isEmpty ? nil : nickname
                        )
                        isSaved = true
                        showingSaveSheet = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Helpers

    private func cardHeader(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(.blue)
            Text(title)
                .font(.headline)
        }
        .padding()
    }

    private func infoRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 120, alignment: .leading)
            Text(value)
                .multilineTextAlignment(.trailing)
            Spacer()
        }
        .font(.subheadline)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - TrackingEventRow

struct TrackingEventRow: View {
    let event: TrackingEvent

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 2) {
                Text(event.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.caption.bold())
                Text(event.timestamp.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 52)

            VStack(alignment: .leading, spacing: 2) {
                Text(event.description)
                    .font(.subheadline)
                if let location = event.location {
                    Text(location.formatted)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
