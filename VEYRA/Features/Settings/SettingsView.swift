//
//  SettingsView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct SettingsView: View {
    private let environment: AppEnvironment
    @Bindable private var coordinator: AppCoordinator

    @State private var profile: UserProfile?
    @State private var syncStatusMessage: String?
    @State private var isSyncing = false
    @State private var exportURL: URL?
    @State private var isDeleteConfirmPresented = false
    @State private var isLogoutConfirmPresented = false

    public init(environment: AppEnvironment, coordinator: AppCoordinator) {
        self.environment = environment
        self.coordinator = coordinator
    }

    public var body: some View {
        NavigationStack {
            Form {
                if let profile {
                    profileHeaderSection(profile)
                    preferencesSection(profile)
                    notificationsSection(profile)
                    securityPrivacySection(profile)
                    dataAndSyncSection(profile)
                    accountSection
                } else {
                    ProgressView()
                }
            }
            .scrollContentBackground(.hidden)
            .background(VeyraColors.backgroundPrimary)
            .navigationTitle("Settings")
            .task {
                await loadProfile()
            }
        }
    }

    private func profileHeaderSection(_ profile: UserProfile) -> some View {
        Section("Profile") {
            HStack(spacing: VeyraSpacing.md) {
                VeyraBrandMark(size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.fullName)
                        .font(VeyraTypography.headline)
                        .foregroundStyle(VeyraColors.textPrimary)
                    Text(profile.email.isEmpty ? "Local Encrypted Ledger" : profile.email)
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.textSecondary)
                }
            }
            .padding(.vertical, 4)

            Picker("Currency", selection: Binding(
                get: { profile.currencyCode },
                set: { newCode in
                    var updated = profile
                    updated.currencyCode = newCode
                    saveProfile(updated)
                }
            )) {
                ForEach(CurrencyOption.supported) { item in
                    Text("\(item.code) — \(item.name)").tag(item.code)
                }
            }
        }
    }

    private func preferencesSection(_ profile: UserProfile) -> some View {
        Section("Appearance") {
            Picker("Theme", selection: Binding(
                get: { coordinator.appearancePreference },
                set: { pref in
                    Task {
                        await coordinator.updateAppearance(pref)
                        await loadProfile()
                    }
                }
            )) {
                ForEach(AppearancePreference.allCases) { pref in
                    Text(pref.displayName).tag(pref)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func notificationsSection(_ profile: UserProfile) -> some View {
        Section("Notifications") {
            Toggle("Budget Threshold Alerts (80%)", isOn: Binding(
                get: { profile.notificationPreferences.budgetThresholdsEnabled },
                set: { enabled in
                    updateNotificationPref(enabled: enabled) { $0.budgetThresholdsEnabled = enabled }
                }
            ))
            Toggle("Overspending Alerts", isOn: Binding(
                get: { profile.notificationPreferences.overspendingAlertsEnabled },
                set: { enabled in
                    updateNotificationPref(enabled: enabled) { $0.overspendingAlertsEnabled = enabled }
                }
            ))
            Toggle("Savings Goal Reminders", isOn: Binding(
                get: { profile.notificationPreferences.goalRemindersEnabled },
                set: { enabled in
                    updateNotificationPref(enabled: enabled) { $0.goalRemindersEnabled = enabled }
                }
            ))
            Toggle("Monthly Summary Reminder", isOn: Binding(
                get: { profile.notificationPreferences.monthlySummaryEnabled },
                set: { enabled in
                    updateNotificationPref(enabled: enabled) { $0.monthlySummaryEnabled = enabled }
                    Task { await environment.notificationService.scheduleMonthlySummaryReminder(enabled: enabled) }
                }
            ))
        }
    }

    private func securityPrivacySection(_ profile: UserProfile) -> some View {
        Section("Security & Privacy") {
            Toggle("Face ID App Lock", isOn: Binding(
                get: { profile.biometricLockEnabled },
                set: { enabled in
                    Task {
                        if enabled {
                            let ok = await environment.biometricService.authenticate(reason: "Enable Face ID Lock for VEYRA")
                            guard ok else { return }
                        }
                        var updated = profile
                        updated.biometricLockEnabled = enabled
                        saveProfile(updated)
                    }
                }
            ))

            Toggle("AI Insights Data Consent", isOn: Binding(
                get: { profile.aiDataConsentGranted },
                set: { enabled in
                    var updated = profile
                    updated.aiDataConsentGranted = enabled
                    saveProfile(updated)
                }
            ))
        }
    }

    private func dataAndSyncSection(_ profile: UserProfile) -> some View {
        Section("Data & Cloud Sync") {
            Button {
                Task { await runManualSync() }
            } label: {
                HStack {
                    Label(isSyncing ? "Syncing..." : "Sync Pending Changes", systemImage: "arrow.triangle.2.circlepath")
                    Spacer()
                    if isSyncing { ProgressView() }
                }
            }

            if let syncStatusMessage {
                Text(syncStatusMessage)
                    .font(VeyraTypography.caption)
                    .foregroundStyle(VeyraColors.textSecondary)
            }

            if let exportURL {
                ShareLink(item: exportURL) {
                    Label("Share Exported Ledger CSV", systemImage: "square.and.arrow.up")
                }
            } else {
                Button {
                    Task { await prepareCSVExport(currency: profile.currencyCode) }
                } label: {
                    Label("Export All Transactions (CSV)", systemImage: "doc.text")
                }
            }
        }
    }

    private var accountSection: some View {
        Section("Account") {
            Button("Sign Out") {
                isLogoutConfirmPresented = true
            }
            .foregroundStyle(VeyraColors.textPrimary)

            Button("Delete Account & Local Data", role: .destructive) {
                isDeleteConfirmPresented = true
            }
        }
        .confirmationDialog("Sign Out of VEYRA?", isPresented: $isLogoutConfirmPresented, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) {
                Task { await coordinator.signOut() }
            }
        }
        .confirmationDialog("Delete Account & All Data?", isPresented: $isDeleteConfirmPresented, titleVisibility: .visible) {
            Button("Delete Everything", role: .destructive) {
                Task {
                    try? await environment.authRepository.deleteAccount()
                    coordinator.handleAccountDeleted()
                }
            }
        } message: {
            Text("This permanently erases your local financial database, budgets, goals, and Keychain credentials.")
        }
    }

    private func loadProfile() async {
        self.profile = try? await environment.financeRepository.fetchUserProfile()
    }

    private func saveProfile(_ updated: UserProfile) {
        self.profile = updated
        Task {
            try? await environment.financeRepository.saveUserProfile(updated)
            await coordinator.reloadProfile()
        }
    }

    private func updateNotificationPref(enabled: Bool, mutate: @escaping (inout NotificationPreferences) -> Void) {
        guard var current = profile else { return }
        Task {
            if enabled {
                _ = await environment.notificationService.requestPermission()
            }
            mutate(&current.notificationPreferences)
            saveProfile(current)
        }
    }

    private func runManualSync() async {
        isSyncing = true
        defer { isSyncing = false }
        if !environment.configuration.isRemoteBackendConfigured {
            syncStatusMessage = "Running in offline-first mode. Remote API URL is configured via .xcconfig."
            return
        }
        do {
            let count = try await environment.financeRepository.syncPendingChanges()
            syncStatusMessage = "Synced \(count) pending record(s)."
        } catch {
            syncStatusMessage = error.localizedDescription
        }
    }

    private func prepareCSVExport(currency: String) async {
        let txs = (try? await environment.financeRepository.fetchTransactions(filter: nil)) ?? []
        let csv = AnalyticsAndReportUseCase().generateCSV(transactions: txs, currencyCode: currency)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEYRA_Full_Ledger.csv")
        try? csv.write(to: url, atomically: true, encoding: .utf8)
        self.exportURL = url
    }
}
