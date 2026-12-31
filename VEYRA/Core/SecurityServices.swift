//
//  SecurityServices.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import LocalAuthentication
import Security
import UserNotifications

// MARK: - Keychain Storage

public enum KeychainError: Error, LocalizedError, Equatable {
    case unexpectedStatus(OSStatus)
    case encodingFailed

    public var errorDescription: String? {
        switch self {
        case .unexpectedStatus(let status):
            return "Secure storage operation failed (status \(status))."
        case .encodingFailed:
            return "Failed to encode sensitive item for secure storage."
        }
    }
}

public protocol KeychainStoring: Sendable {
    func save(_ value: String, forKey key: String) throws
    func read(forKey key: String) throws -> String?
    func delete(forKey key: String) throws
}

public enum KeychainKeys {
    public static let accessToken = "veyra.auth.access_token"
    public static let refreshToken = "veyra.auth.refresh_token"
    public static let sessionExpiry = "veyra.auth.session_expiry"
    public static let activeUserID = "veyra.auth.active_user_id"
    public static let localCredentialHash = "veyra.auth.local_credential_hash"
}

public final class KeychainStore: KeychainStoring, @unchecked Sendable {
    private let service: String
    private let lock = NSLock()

    public init(service: String = "com.ranjithkumar.veyra.keychain") {
        self.service = service
    }

    public func save(_ value: String, forKey key: String) throws {
        guard let data = value.data(using: .utf8) else { throw KeychainError.encodingFailed }
        lock.lock()
        defer { lock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)

        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError.unexpectedStatus(status) }
    }

    public func read(forKey key: String) throws -> String? {
        lock.lock()
        defer { lock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainError.unexpectedStatus(status) }
        guard let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public func delete(forKey key: String) throws {
        lock.lock()
        defer { lock.unlock() }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }
}

// MARK: - Biometric Authentication

public enum BiometricAvailability: Equatable, Sendable {
    case faceID
    case touchID
    case unavailable
}

public protocol BiometricAuthenticating: Sendable {
    func availability() -> BiometricAvailability
    func authenticate(reason: String) async -> Bool
}

public final class BiometricAuthService: BiometricAuthenticating, @unchecked Sendable {
    public init() {}

    public func availability() -> BiometricAvailability {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .unavailable
        }
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        default: return .unavailable
        }
    }

    public func authenticate(reason: String = "Unlock VEYRA to view your financial data") async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Use Passcode"
        var error: NSError?

        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        guard context.canEvaluatePolicy(policy, error: &error) else { return false }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(policy, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}

// MARK: - Local Notifications

public struct NotificationPreferences: Codable, Equatable, Sendable {
    public var budgetThresholdsEnabled: Bool
    public var overspendingAlertsEnabled: Bool
    public var goalRemindersEnabled: Bool
    public var monthlySummaryEnabled: Bool

    public init(
        budgetThresholdsEnabled: Bool = true,
        overspendingAlertsEnabled: Bool = true,
        goalRemindersEnabled: Bool = true,
        monthlySummaryEnabled: Bool = true
    ) {
        self.budgetThresholdsEnabled = budgetThresholdsEnabled
        self.overspendingAlertsEnabled = overspendingAlertsEnabled
        self.goalRemindersEnabled = goalRemindersEnabled
        self.monthlySummaryEnabled = monthlySummaryEnabled
    }
}

public protocol NotificationServicing: Sendable {
    func requestPermission() async -> Bool
    func scheduleBudgetAlert(budgetName: String, percentUsed: Int, isOverspent: Bool) async
    func scheduleGoalCompletion(goalTitle: String) async
    func scheduleMonthlySummaryReminder(enabled: Bool) async
}

public final class NotificationService: NotificationServicing, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    public init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    public func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            PrivacyLogger.warning("Notification authorization failed.")
            return false
        }
    }

    public func scheduleBudgetAlert(budgetName: String, percentUsed: Int, isOverspent: Bool) async {
        let content = UNMutableNotificationContent()
        content.title = isOverspent ? "Budget Exceeded: \(budgetName)" : "Budget Alert: \(budgetName)"
        content.body = isOverspent
            ? "You have reached \(percentUsed)% of your \(budgetName) limit."
            : "You have used \(percentUsed)% of your \(budgetName) budget."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let id = "veyra.budget.\(budgetName.lowercased().replacingOccurrences(of: " ", with: "_"))"
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    public func scheduleGoalCompletion(goalTitle: String) async {
        let content = UNMutableNotificationContent()
        content.title = "Savings Goal Reached"
        content.body = "Congratulations — you reached 100% of your \(goalTitle) goal."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "veyra.goal.complete.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    public func scheduleMonthlySummaryReminder(enabled: Bool) async {
        let identifier = "veyra.monthly.summary"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard enabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Monthly Financial Summary Ready"
        content.body = "Open VEYRA to review your monthly cash flow, budgets, and AI insights."
        content.sound = .default

        var comps = DateComponents()
        comps.day = 1
        comps.hour = 9
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }
}
