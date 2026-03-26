import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authService: AuthService
    @State private var config: AuthConfiguration = .empty
    @State private var isValidating = false
    @State private var validationMessage: String?
    @State private var validationSuccess = false
    @State private var showingSecret = false

    var body: some View {
        NavigationStack {
            Form {
                authSection
                connectionSection
                aboutSection
            }
            .navigationTitle("Settings")
            .onAppear {
                config = authService.loadConfiguration()
            }
        }
    }

    // MARK: - Auth Section

    private var authSection: some View {
        Section {
            LabeledContent("Client ID") {
                TextField("Azure AD Client ID", text: $config.clientId)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.trailing)
            }

            LabeledContent("Client Secret") {
                HStack {
                    if showingSecret {
                        TextField("Client Secret", text: $config.clientSecret)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .multilineTextAlignment(.trailing)
                    } else {
                        SecureField("Client Secret", text: $config.clientSecret)
                            .multilineTextAlignment(.trailing)
                    }
                    Button {
                        showingSecret.toggle()
                    } label: {
                        Image(systemName: showingSecret ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                }
            }

            LabeledContent("Tenant ID") {
                TextField("Azure AD Tenant ID", text: $config.tenantId)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.trailing)
            }

            LabeledContent("Scope") {
                TextField("OAuth Scope", text: $config.scope)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.trailing)
                    .font(.footnote)
            }
        } header: {
            Label("API Credentials", systemImage: "key.fill")
        } footer: {
            Text("Obtain credentials from the TForce Freight Developer Portal at developer.tforcefreight.com")
                .font(.footnote)
        }
    }

    // MARK: - Connection Section

    private var connectionSection: some View {
        Section {
            Button {
                saveAndValidate()
            } label: {
                HStack {
                    if isValidating {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Validating…")
                    } else {
                        Image(systemName: "checkmark.shield.fill")
                        Text("Save & Validate Connection")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .disabled(isValidating || !config.isConfigured)

            if let message = validationMessage {
                HStack(spacing: 8) {
                    Image(systemName: validationSuccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(validationSuccess ? .green : .red)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(validationSuccess ? .green : .red)
                }
            }

            HStack {
                Text("Status")
                Spacer()
                if authService.isAuthenticated {
                    Label("Connected", systemImage: "circle.fill")
                        .foregroundStyle(.green)
                        .font(.subheadline)
                } else {
                    Label("Not connected", systemImage: "circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                }
            }

            if authService.isAuthenticated {
                Button(role: .destructive) {
                    authService.signOut()
                } label: {
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }
        } header: {
            Label("Connection", systemImage: "network")
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        Section {
            LabeledContent("API Version", value: "v1")
            LabeledContent("Base URL", value: "api.tforcefreight.com")
            LabeledContent("Auth Provider", value: "Azure AD / MSAL")
            Link(destination: URL(string: "https://developer.tforcefreight.com")!) {
                HStack {
                    Label("Developer Portal", systemImage: "safari")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }
        } header: {
            Label("About", systemImage: "info.circle.fill")
        }
    }

    // MARK: - Save & Validate

    private func saveAndValidate() {
        authService.saveConfiguration(config)
        isValidating = true
        validationMessage = nil

        Task {
            await authService.validateAndConnect()
            isValidating = false
            if authService.isAuthenticated {
                validationSuccess = true
                validationMessage = "Successfully connected to TForce Freight API"
            } else {
                validationSuccess = false
                validationMessage = authService.error ?? "Connection failed"
            }
        }
    }
}
