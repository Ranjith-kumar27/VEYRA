//
//  UserProfile.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct UserProfile: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var email: String
    public var fullName: String
    public var currencyCode: String
    public var countryCode: String
    public var monthlyIncomeTarget: Decimal
    public var savingsTargetPercentage: Double
    public var appearancePreference: AppearancePreference
    public var biometricLockEnabled: Bool
    public var aiDataConsentGranted: Bool
    public var notificationPreferences: NotificationPreferences
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        email: String,
        fullName: String,
        currencyCode: String = "INR",
        countryCode: String = "IN",
        monthlyIncomeTarget: Decimal = 0,
        savingsTargetPercentage: Double = 20,
        appearancePreference: AppearancePreference = .system,
        biometricLockEnabled: Bool = false,
        aiDataConsentGranted: Bool = false,
        notificationPreferences: NotificationPreferences = NotificationPreferences(),
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.email = email
        self.fullName = fullName
        self.currencyCode = currencyCode
        self.countryCode = countryCode
        self.monthlyIncomeTarget = monthlyIncomeTarget
        self.savingsTargetPercentage = savingsTargetPercentage
        self.appearancePreference = appearancePreference
        self.biometricLockEnabled = biometricLockEnabled
        self.aiDataConsentGranted = aiDataConsentGranted
        self.notificationPreferences = notificationPreferences
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct CurrencyOption: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String
    public let symbol: String

    public var id: String { code }

    public static let supported: [CurrencyOption] = [
        CurrencyOption(code: "INR", name: "Indian Rupee", symbol: "₹"),
        CurrencyOption(code: "USD", name: "US Dollar", symbol: "$"),
        CurrencyOption(code: "EUR", name: "Euro", symbol: "€"),
        CurrencyOption(code: "GBP", name: "British Pound", symbol: "£"),
        CurrencyOption(code: "AED", name: "UAE Dirham", symbol: "د.إ"),
        CurrencyOption(code: "SGD", name: "Singapore Dollar", symbol: "S$"),
        CurrencyOption(code: "CAD", name: "Canadian Dollar", symbol: "CA$"),
        CurrencyOption(code: "AUD", name: "Australian Dollar", symbol: "A$")
    ]
}

public struct CountryOption: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String
    public let defaultCurrency: String

    public var id: String { code }

    public static let supported: [CountryOption] = [
        CountryOption(code: "IN", name: "India", defaultCurrency: "INR"),
        CountryOption(code: "US", name: "United States", defaultCurrency: "USD"),
        CountryOption(code: "GB", name: "United Kingdom", defaultCurrency: "GBP"),
        CountryOption(code: "DE", name: "Germany", defaultCurrency: "EUR"),
        CountryOption(code: "AE", name: "United Arab Emirates", defaultCurrency: "AED"),
        CountryOption(code: "SG", name: "Singapore", defaultCurrency: "SGD"),
        CountryOption(code: "CA", name: "Canada", defaultCurrency: "CAD"),
        CountryOption(code: "AU", name: "Australia", defaultCurrency: "AUD")
    ]
}
