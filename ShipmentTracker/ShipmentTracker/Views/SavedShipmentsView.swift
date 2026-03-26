import SwiftUI

struct SavedShipmentsView: View {
    @EnvironmentObject var trackingService: TrackingService
    @State private var selectedShipment: Shipment?
    @State private var showingDetail = false
    @State private var editingShipment: SavedShipment?
    @State private var nickname = ""
    @State private var addingPRO = false
    @State private var newPRONumber = ""
    @State private var isRefreshing = false

    var body: some View {
        NavigationStack {
            Group {
                if trackingService.savedShipments.isEmpty {
                    emptyState
                } else {
                    savedList
                }
            }
            .navigationTitle("Saved Shipments")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        if !trackingService.savedShipments.isEmpty {
                            Button {
                                Task { await refreshAll() }
                            } label: {
                                if isRefreshing {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                }
                            }
                            .disabled(isRefreshing)
                        }
                        Button {
                            addingPRO = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $addingPRO) {
                addPROSheet
            }
            .sheet(item: $editingShipment) { saved in
                editNicknameSheet(saved: saved)
            }
            .navigationDestination(isPresented: $showingDetail) {
                if let shipment = selectedShipment {
                    ShipmentDetailView(shipment: shipment)
                }
            }
            .overlay {
                if let error = trackingService.error {
                    ErrorBanner(message: error) {
                        trackingService.error = nil
                    }
                    .padding()
                    .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
        }
    }

    // MARK: - Saved List

    private var savedList: some View {
        List {
            ForEach(trackingService.savedShipments) { saved in
                SavedShipmentRow(saved: saved) {
                    if let shipment = saved.cachedShipment {
                        selectedShipment = shipment
                        showingDetail = true
                    } else {
                        Task {
                            do {
                                let shipment = try await trackingService.trackShipment(proNumber: saved.proNumber)
                                selectedShipment = shipment
                                showingDetail = true
                            } catch {
                                trackingService.error = error.localizedDescription
                            }
                        }
                    }
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        trackingService.removeSavedShipment(saved)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading) {
                    Button {
                        nickname = saved.nickname ?? ""
                        editingShipment = saved
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    .tint(.blue)
                }
                .contextMenu {
                    Button {
                        nickname = saved.nickname ?? ""
                        editingShipment = saved
                    } label: {
                        Label("Edit Nickname", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        trackingService.removeSavedShipment(saved)
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
        .refreshable {
            await refreshAll()
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bookmark")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("No Saved Shipments")
                .font(.title3.bold())
            Text("Save shipments to quickly check their status")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button {
                addingPRO = true
            } label: {
                Label("Add PRO Number", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Add PRO Sheet

    private var addPROSheet: some View {
        NavigationStack {
            Form {
                Section("Track New Shipment") {
                    TextField("PRO Number", text: $newPRONumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle("Add Shipment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        newPRONumber = ""
                        addingPRO = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let pro = newPRONumber.trimmingCharacters(in: .whitespaces)
                        if !pro.isEmpty {
                            trackingService.saveShipment(proNumber: pro)
                            newPRONumber = ""
                        }
                        addingPRO = false
                    }
                    .disabled(newPRONumber.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Edit Nickname Sheet

    private func editNicknameSheet(saved: SavedShipment) -> some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("PRO Number") {
                        Text(saved.proNumber).foregroundStyle(.secondary)
                    }
                    TextField("Nickname (optional)", text: $nickname)
                }
            }
            .navigationTitle("Edit Nickname")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { editingShipment = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        trackingService.updateNickname(for: saved, nickname: nickname)
                        editingShipment = nil
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Refresh

    private func refreshAll() async {
        isRefreshing = true
        await trackingService.refreshAllSaved()
        isRefreshing = false
    }
}

// MARK: - SavedShipmentRow

struct SavedShipmentRow: View {
    let saved: SavedShipment
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if let shipment = saved.cachedShipment {
                    StatusIcon(status: shipment.status)
                        .frame(width: 36, height: 36)
                } else {
                    ZStack {
                        Circle().fill(.secondary.opacity(0.1))
                        Image(systemName: "shippingbox")
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 36, height: 36)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(saved.displayName)
                        .font(.headline)
                    if saved.nickname != nil {
                        Text(saved.proNumber)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let shipment = saved.cachedShipment {
                        Text(shipment.displayStatus)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Tap to load")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    if let shipment = saved.cachedShipment, let eta = shipment.estimatedDelivery {
                        Text(eta.formatted(.dateTime.month(.abbreviated).day()))
                            .font(.caption.bold())
                        Text("ETA").font(.caption2).foregroundStyle(.secondary)
                    }
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
