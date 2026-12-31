//
//  AppConfiguration.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import UIKit
import WidgetKit
import os

public enum AppEnvironmentMode: String, Sendable {
    case development
    case production
}

public struct AppConfiguration: Sendable {
    public let environment: AppEnvironmentMode
    public let apiBaseURL: URL?
    public let publicAnonKey: String
    public let appGroupIdentifier: String

    public var isRemoteBackendConfigured: Bool {
        guard let apiBaseURL else { return false }
        let host = apiBaseURL.host ?? ""
        return !host.isEmpty && !host.contains("example.com") && !publicAnonKey.contains("REPLACE_WITH")
    }

    public static func load(from bundle: Bundle = .main) -> AppConfiguration {
        let info = bundle.infoDictionary ?? [:]
        let envRaw = (info["VEYRA_ENV"] as? String) ?? "development"
        let env = AppEnvironmentMode(rawValue: envRaw) ?? .development
        let urlString = info["VEYRA_API_BASE_URL"] as? String ?? ""
        let parsedURL = URL(string: urlString)
        let anonKey = (info["VEYRA_PUBLIC_ANON_KEY"] as? String) ?? ""
        let appGroup = (info["VEYRA_APP_GROUP"] as? String) ?? "group.com.ranjithkumar.veyra.shared"

        return AppConfiguration(
            environment: env,
            apiBaseURL: parsedURL,
            publicAnonKey: anonKey,
            appGroupIdentifier: appGroup
        )
    }
}

public enum VeyraCurrencyFormatter {
    public static func format(_ amount: Decimal, currencyCode: String, showPlusSign: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2

        let nsAmount = NSDecimalNumber(decimal: amount)
        let formatted = formatter.string(from: nsAmount) ?? "\(currencyCode) \(nsAmount)"
        if showPlusSign && amount > 0 {
            return "+\(formatted)"
        }
        return formatted
    }

    public static func compact(_ amount: Decimal, currencyCode: String) -> String {
        let doubleValue = NSDecimalNumber(decimal: amount).doubleValue
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: doubleValue)) ?? "\(currencyCode) \(Int(doubleValue))"
    }
}

public enum VeyraDateFormatter {
    public static func monthYear(_ date: Date) -> String {
        date.formatted(.dateTime.month(.wide).year())
    }

    public static func shortDate(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    public static func dateTime(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    public static func monthKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", comps.year ?? 2026, comps.month ?? 1)
    }
}

public enum InputValidator {
    public static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}$"#
        return trimmed.range(of: pattern, options: .regularExpression) != nil
    }

    public static func isStrongPassword(_ password: String) -> Bool {
        guard password.count >= 8 else { return false }
        return password.rangeOfCharacter(from: .letters) != nil &&
               password.rangeOfCharacter(from: .decimalDigits) != nil
    }

    public static func parsePositiveAmount(_ text: String) -> Decimal? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
        guard let value = Decimal(string: cleaned), value > 0 else { return nil }
        return value
    }
}

public enum PrivacyLogger {
    private static let logger = Logger(subsystem: "com.ranjithkumar.veyra", category: "VeyraApp")

    public static func info(_ message: String) { logger.info("\(message, privacy: .public)") }
    public static func warning(_ message: String) { logger.warning("\(message, privacy: .public)") }
    public static func error(_ message: String) { logger.error("\(message, privacy: .public)") }
}

public enum HapticFeedback {
    public static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    public static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

public struct WidgetFinancialSnapshot: Codable, Sendable {
    public let availableBalance: Decimal
    public let monthlyExpenses: Decimal
    public let budgetUtilization: Double
    public let currencyCode: String
    public let updatedAt: Date

    public init(
        availableBalance: Decimal,
        monthlyExpenses: Decimal,
        budgetUtilization: Double,
        currencyCode: String,
        updatedAt: Date = Date()
    ) {
        self.availableBalance = availableBalance
        self.monthlyExpenses = monthlyExpenses
        self.budgetUtilization = budgetUtilization
        self.currencyCode = currencyCode
        self.updatedAt = updatedAt
    }
}

public enum WidgetSnapshotStore {
    private static let snapshotKey = "veyra.widget.financial_snapshot"

    public static func save(_ snapshot: WidgetFinancialSnapshot, appGroup: String) {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let data = try? JSONEncoder().encode(snapshot) else {
            return
        }
        defaults.set(data, forKey: snapshotKey)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
