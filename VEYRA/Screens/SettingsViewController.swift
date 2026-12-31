//
//  SettingsViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class SettingsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    @IBOutlet private weak var tableView: UITableView!

    private var profile: UserProfile?

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        tableView.dataSource = self
        tableView.delegate = self
        configureBrandHeader()
    }

    private func configureBrandHeader() {
        let header = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 76))
        let logo = UIImageView(image: UIImage(named: "BrandLogo"))
        logo.frame = CGRect(x: 20, y: 14, width: 48, height: 48)
        logo.contentMode = .scaleAspectFit
        logo.layer.cornerRadius = 12
        logo.clipsToBounds = true

        let title = UILabel(frame: CGRect(x: 80, y: 16, width: 220, height: 22))
        title.text = "VEYRA"
        title.font = .systemFont(ofSize: 18, weight: .bold)
        title.textColor = VeyraColors.textPrimary

        let subtitle = UILabel(frame: CGRect(x: 80, y: 38, width: 220, height: 18))
        subtitle.text = "Your Money. Your Future."
        subtitle.font = .systemFont(ofSize: 13, weight: .medium)
        subtitle.textColor = VeyraColors.accentPrimary

        header.addSubview(logo)
        header.addSubview(title)
        header.addSubview(subtitle)
        tableView.tableHeaderView = header
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadProfile()
    }

    private func loadProfile() {
        Task { @MainActor in
            self.profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
            tableView.reloadData()
        }
    }

    private func save(_ updated: UserProfile) {
        self.profile = updated
        Task { @MainActor in
            try? await AppServices.shared.financeRepository.saveUserProfile(updated)
            SceneDelegate.current?.applyAppearance(updated.appearancePreference)
            tableView.reloadData()
        }
    }

    public func numberOfSections(in tableView: UITableView) -> Int { 4 }

    public func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        ["Profile & Currency", "Appearance & Notifications", "Security & Sync", "Account"][section]
    }

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        [2, 3, 3, 2][section]
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SettingsCell")
            ?? UITableViewCell(style: .value1, reuseIdentifier: "SettingsCell")
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.textLabel?.textColor = VeyraColors.textPrimary

        guard let profile else {
            cell.textLabel?.text = "Loading..."
            return cell
        }

        switch (indexPath.section, indexPath.row) {
        case (0, 0):
            cell.textLabel?.text = "Display Name"
            cell.detailTextLabel?.text = profile.fullName
        case (0, 1):
            cell.textLabel?.text = "Currency"
            cell.detailTextLabel?.text = profile.currencyCode
            cell.accessoryType = .disclosureIndicator
        case (1, 0):
            cell.textLabel?.text = "Appearance"
            cell.detailTextLabel?.text = profile.appearancePreference.displayName
            cell.accessoryType = .disclosureIndicator
        case (1, 1):
            cell.textLabel?.text = "Budget & Goal Notifications"
            cell.detailTextLabel?.text = profile.notificationPreferences.budgetThresholdsEnabled ? "On" : "Off"
        case (1, 2):
            cell.textLabel?.text = "AI Financial Insights Consent"
            cell.detailTextLabel?.text = profile.aiDataConsentGranted ? "Enabled" : "Off"
        case (2, 0):
            cell.textLabel?.text = "Face ID App Lock"
            cell.detailTextLabel?.text = profile.biometricLockEnabled ? "Enabled" : "Off"
        case (2, 1):
            cell.textLabel?.text = "Sync Pending Changes"
            cell.detailTextLabel?.text = AppServices.shared.configuration.isRemoteBackendConfigured ? "Cloud Ready" : "Offline Mode"
        case (2, 2):
            cell.textLabel?.text = "Export Full Ledger (CSV)"
            cell.detailTextLabel?.text = nil
            cell.accessoryType = .disclosureIndicator
        case (3, 0):
            cell.textLabel?.text = "Sign Out"
            cell.detailTextLabel?.text = nil
        case (3, 1):
            cell.textLabel?.text = "Delete Account & Local Data"
            cell.textLabel?.textColor = VeyraColors.expenseNegative
            cell.detailTextLabel?.text = nil
        default:
            break
        }
        return cell
    }

    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard var current = profile else { return }

        switch (indexPath.section, indexPath.row) {
        case (0, 1):
            let sheet = UIAlertController(title: "Select Currency", message: nil, preferredStyle: .actionSheet)
            for item in CurrencyOption.supported {
                sheet.addAction(UIAlertAction(title: "\(item.code) — \(item.name)", style: .default) { _ in
                    current.currencyCode = item.code
                    self.save(current)
                })
            }
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(sheet, animated: true)

        case (1, 0):
            let sheet = UIAlertController(title: "Appearance", message: nil, preferredStyle: .actionSheet)
            for pref in AppearancePreference.allCases {
                sheet.addAction(UIAlertAction(title: pref.displayName, style: .default) { _ in
                    current.appearancePreference = pref
                    self.save(current)
                })
            }
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(sheet, animated: true)

        case (1, 1):
            let next = !current.notificationPreferences.budgetThresholdsEnabled
            Task { @MainActor in
                if next { _ = await AppServices.shared.notificationService.requestPermission() }
                current.notificationPreferences.budgetThresholdsEnabled = next
                current.notificationPreferences.overspendingAlertsEnabled = next
                current.notificationPreferences.goalRemindersEnabled = next
                current.notificationPreferences.monthlySummaryEnabled = next
                await AppServices.shared.notificationService.scheduleMonthlySummaryReminder(enabled: next)
                self.save(current)
            }

        case (1, 2):
            current.aiDataConsentGranted.toggle()
            save(current)

        case (2, 0):
            let target = !current.biometricLockEnabled
            Task { @MainActor in
                if target {
                    let ok = await AppServices.shared.biometricService.authenticate(reason: "Enable Face ID Lock")
                    guard ok else { return }
                }
                current.biometricLockEnabled = target
                self.save(current)
            }

        case (2, 1):
            Task { @MainActor in
                let count = (try? await AppServices.shared.financeRepository.syncPendingChanges()) ?? 0
                let msg = AppServices.shared.configuration.isRemoteBackendConfigured
                    ? "Synced \(count) pending record(s)."
                    : "Operating in offline-first local mode."
                let alert = UIAlertController(title: "Sync Status", message: msg, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            }

        case (2, 2):
            Task { @MainActor in
                let txs = (try? await AppServices.shared.financeRepository.fetchTransactions(filter: nil)) ?? []
                let csv = AnalyticsAndReportUseCase().generateCSV(transactions: txs, currencyCode: current.currencyCode)
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEYRA_Full_Ledger.csv")
                try? csv.write(to: url, atomically: true, encoding: .utf8)
                let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                self.present(share, animated: true)
            }

        case (3, 0):
            Task { @MainActor in
                try? await AppServices.shared.authRepository.logout()
                SceneDelegate.current?.showStoryboardScreen(identifier: "AuthVC")
            }

        case (3, 1):
            let confirm = UIAlertController(title: "Delete Account?", message: "This erases all local transactions, budgets, goals, and Keychain credentials.", preferredStyle: .alert)
            confirm.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            confirm.addAction(UIAlertAction(title: "Delete Everything", style: .destructive) { _ in
                Task { @MainActor in
                    try? await AppServices.shared.authRepository.deleteAccount()
                    SceneDelegate.current?.handleAccountDeleted()
                }
            })
            present(confirm, animated: true)

        default:
            break
        }
    }
}
