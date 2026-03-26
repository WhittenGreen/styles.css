import SwiftUI

struct HomeView: View {
    @EnvironmentObject var trackingService: TrackingService
    @State private var searchText = ""
    @State private var searchMode: SearchMode = .proNumber
    @State private var isSearching = false
    @State private var searchResult: Shipment?
    @State private var searchResults: [Shipment] = []
    @State private var error: String?
    @State private var showingDetail = false
    @State private var selectedShipment: Shipment?

    enum SearchMode: String, CaseIterable {
        case proNumber = "PRO Number"
        case reference = "Reference #"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                    .padding()

                if let error {
                    ErrorBanner(message: error) {
                        self.error = nil
                    }
                    .padding(.horizontal)
                }

                if isSearching {
                    ProgressView("Searching…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if !searchResults.isEmpty {
                    searchResultsList
                } else if let result = searchResult {
                    ShipmentSummaryCard(shipment: result) {
                        selectedShipment = result
                        showingDetail = true
                    }
                    .padding()
                    Spacer()
                } else {
                    emptyState
                }
            }
            .navigationTitle("TForce Tracker")
            .navigationDestination(isPresented: $showingDetail) {
                if let shipment = selectedShipment {
                    ShipmentDetailView(shipment: shipment)
                }
            }
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        VStack(spacing: 8) {
            Picker("Search Mode", selection: $searchMode) {
                ForEach(SearchMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField(
                    searchMode == .proNumber ? "Enter PRO number" : "Enter reference number",
                    text: $searchText
                )
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .onSubmit { performSearch() }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        searchResult = nil
                        searchResults = []
                        error = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            Button(action: performSearch) {
                Label("Search", systemImage: "arrow.right.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(searchText.trimmingCharacters(in: .whitespaces).isEmpty || isSearching)
        }
    }

    // MARK: - Results List

    private var searchResultsList: some View {
        List(searchResults) { shipment in
            Button {
                selectedShipment = shipment
                showingDetail = true
            } label: {
                ShipmentRow(shipment: shipment)
            }
            .buttonStyle(.plain)
        }
        .listStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "shippingbox")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("Enter a PRO number or reference to track a shipment")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    // MARK: - Search Action

    private func performSearch() {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return }

        isSearching = true
        error = nil
        searchResult = nil
        searchResults = []

        Task {
            defer { isSearching = false }
            do {
                switch searchMode {
                case .proNumber:
                    let shipment = try await trackingService.trackShipment(proNumber: query)
                    searchResult = shipment
                case .reference:
                    let results = try await trackingService.searchByReference(referenceNumber: query)
                    searchResults = results
                }
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

// MARK: - ShipmentRow

struct ShipmentRow: View {
    let shipment: Shipment

    var body: some View {
        HStack(spacing: 12) {
            StatusIcon(status: shipment.status)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(shipment.proNumber)
                    .font(.headline)
                Text(shipment.displayStatus)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let origin = shipment.origin, let dest = shipment.destination {
                    Text("\(origin.formatted) → \(dest.formatted)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
                .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - ShipmentSummaryCard

struct ShipmentSummaryCard: View {
    let shipment: Shipment
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    StatusIcon(status: shipment.status)
                        .frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("PRO: \(shipment.proNumber)")
                            .font(.headline)
                        Text(shipment.displayStatus)
                            .font(.subheadline)
                            .foregroundStyle(statusColor(shipment.status))
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.secondary)
                }

                Divider()

                HStack(spacing: 20) {
                    if let origin = shipment.origin {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("From").font(.caption).foregroundStyle(.secondary)
                            Text(origin.formatted).font(.subheadline)
                        }
                    }
                    if let dest = shipment.destination {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("To").font(.caption).foregroundStyle(.secondary)
                            Text(dest.formatted).font(.subheadline)
                        }
                    }
                }

                if let eta = shipment.estimatedDelivery {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundStyle(.secondary)
                        Text("Est. Delivery: \(eta.formatted(date: .abbreviated, time: .omitted))")
                            .font(.subheadline)
                    }
                }
            }
            .padding()
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    private func statusColor(_ status: ShipmentStatus) -> Color {
        switch status {
        case .delivered: return .green
        case .exception: return .red
        case .outForDelivery: return .orange
        case .inTransit: return .blue
        case .pickup: return .purple
        case .unknown: return .gray
        }
    }
}

// MARK: - StatusIcon

struct StatusIcon: View {
    let status: ShipmentStatus

    var body: some View {
        ZStack {
            Circle()
                .fill(iconColor.opacity(0.15))
            Image(systemName: status.systemImage)
                .foregroundStyle(iconColor)
                .font(.system(size: 18, weight: .semibold))
        }
    }

    private var iconColor: Color {
        switch status {
        case .delivered: return .green
        case .exception: return .red
        case .outForDelivery: return .orange
        case .inTransit: return .blue
        case .pickup: return .purple
        case .unknown: return .gray
        }
    }
}

// MARK: - ErrorBanner

struct ErrorBanner: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
        }
        .padding(12)
        .background(.red.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.red.opacity(0.2), lineWidth: 1))
    }
}
