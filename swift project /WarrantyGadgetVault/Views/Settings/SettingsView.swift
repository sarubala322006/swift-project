import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthenticationService.self) private var authService
    @Environment(AppCoordinator.self) private var coordinator

    @State private var editedName: String = ""
    @State private var isEditingName: Bool = false
    @State private var notificationsEnabled: Bool = false
    @State private var notificationStatusMessage: String?
    @State private var showLogoutConfirmation: Bool = false
    @State private var showSampleDataConfirmation: Bool = false
    @State private var alertMessage: String?

    private let notificationService = NotificationService()

    var body: some View {
        NavigationStack {
            Form {
                userSection
                securitySection
                notificationsSection
                dataSection
                aboutSection
                logoutSection
            }
            .navigationTitle("Settings")
            .onAppear {
                syncPreferences()
            }
            .alert("Edit Display Name", isPresented: $isEditingName) {
                TextField("Full Name", text: $editedName)
                Button("Cancel", role: .cancel) {}
                Button("Save") {
                    authService.updateUserProfile(fullName: editedName)
                }
            } message: {
                Text("Update the display name shown on your dashboard.")
            }
            .alert("Log Out of Vault?", isPresented: $showLogoutConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Log Out", role: .destructive) {
                    coordinator.resetNavigation()
                    authService.logout()
                }
            } message: {
                Text("You will need to enter your local vault password to unlock again.")
            }
            .alert("Load Sample Gadgets?", isPresented: $showSampleDataConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Load Sample Data") {
                    loadSampleGadgets()
                }
            } message: {
                Text("Adds 4 realistic sample gadgets (Active, Expiring Soon, and Expired) to your vault for testing.")
            }
            .alert("Vault Notice", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var userSection: some View {
        Section("User Profile") {
            if let user = authService.currentUser {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(AppConstants.Colors.vaultIndigo.opacity(0.15))
                            .frame(width: 48, height: 48)
                        Text(initials(for: user.fullName))
                            .font(.headline.bold())
                            .foregroundStyle(AppConstants.Colors.vaultIndigo)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(user.fullName)
                            .font(.headline)
                        Text(user.email)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button("Edit") {
                        editedName = user.fullName
                        isEditingName = true
                    }
                    .font(.subheadline)
                }
                .padding(.vertical, 4)

                if let lastAuth = user.lastAuthenticatedAt {
                    HStack {
                        Text("Last Unlocked")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(FormatHelper.formatDate(lastAuth))
                            .font(.subheadline)
                    }
                }
            } else {
                Text("Local Vault User")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var securitySection: some View {
        Section {
            Label("Local Vault Password", systemImage: "lock.fill")
                .foregroundStyle(.primary)
            Text("Your vault is protected by a local password stored securely in the iOS Keychain. To change your password, reset your profile from the login screen.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        } header: {
            Text("Security")
        } footer: {
            Text("All gadget data, receipts, and serial numbers are stored on-device only.")
        }
    }

    private var notificationsSection: some View {
        Section {
            Toggle(isOn: $notificationsEnabled) {
                Label("Warranty Expiry Alerts", systemImage: "bell.badge.fill")
            }
            .onChange(of: notificationsEnabled) { _, newValue in
                Task {
                    await handleNotificationToggle(enabled: newValue)
                }
            }

            if let notificationStatusMessage {
                Text(notificationStatusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Notifications")
        } footer: {
            Text("Receive local reminders 30 days, 7 days, and on the day a gadget warranty expires.")
        }
    }

    private var dataSection: some View {
        Section("Vault Tools") {
            Button {
                showSampleDataConfirmation = true
            } label: {
                Label("Load Sample Gadgets", systemImage: "tray.and.arrow.down.fill")
            }
        }
    }

    private var aboutSection: some View {
        Section("Application Information") {
            HStack {
                Text("Application")
                Spacer()
                Text(AppConstants.appName)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }

            HStack {
                Text("Version")
                Spacer()
                Text("\(AppConstants.appVersion) (\(AppConstants.buildNumber))")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Storage")
                Spacer()
                Text("On-Device SwiftData")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                showLogoutConfirmation = true
            } label: {
                HStack {
                    Spacer()
                    Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                        .fontWeight(.semibold)
                    Spacer()
                }
            }
        }
    }

    private func syncPreferences() {
        notificationsEnabled = authService.currentUser?.notificationsEnabled ?? false
    }

    private func handleNotificationToggle(enabled: Bool) async {
        if enabled {
            let granted = await notificationService.requestAuthorization()
            if granted {
                authService.setNotificationsPreference(true)
                notificationStatusMessage = "Local warranty reminders are active."
                let service = GadgetService(modelContext: modelContext, notificationService: notificationService)
                await service.rescheduleAllReminders()
            } else {
                notificationsEnabled = false
                authService.setNotificationsPreference(false)
                notificationStatusMessage = "Notifications permission was denied. Enable notifications in iOS Settings to receive warranty reminders."
            }
        } else {
            authService.setNotificationsPreference(false)
            await notificationService.cancelAllReminders()
            notificationStatusMessage = "Scheduled warranty reminders have been cleared."
        }
    }

    private func loadSampleGadgets() {
        do {
            try SampleData.populateSampleData(into: modelContext)
            alertMessage = "Added sample gadgets to your vault."
        } catch {
            alertMessage = "Failed to load sample gadgets: \(error.localizedDescription)"
        }
    }

    private func initials(for name: String) -> String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return letters.isEmpty ? "V" : String(letters).uppercased()
    }
}
