//
//  FinanceModels.swift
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
        CurrencyOption(code: "SGD", name: "Singapore Dollar", symbol: "S$")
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
        CountryOption(code: "SG", name: "Singapore", defaultCurrency: "SGD")
    ]
}

public enum TransactionType: String, CaseIterable, Codable, Sendable {
    case income
    case expense

    public var title: String { self == .income ? "Income" : "Expense" }
}

public enum PaymentMethod: String, CaseIterable, Codable, Sendable {
    case card
    case upi
    case bankTransfer
    case cash
    case wallet

    public var title: String {
        switch self {
        case .card: return "Card"
        case .upi: return "UPI"
        case .bankTransfer: return "Bank Transfer"
        case .cash: return "Cash"
        case .wallet: return "Digital Wallet"
        }
    }
}

public enum SyncStatus: String, Codable, Sendable {
    case synced
    case pendingUpload
    case pendingDelete
}

public struct TransactionCategory: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var symbolName: String
    public var hexColor: String
    public var kind: TransactionType
    public var isCustom: Bool
    public var sortOrder: Int

    public init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        hexColor: String,
        kind: TransactionType,
        isCustom: Bool = false,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.hexColor = hexColor
        self.kind = kind
        self.isCustom = isCustom
        self.sortOrder = sortOrder
    }

    public static let defaults: [TransactionCategory] = [
        TransactionCategory(name: "Salary", symbolName: "briefcase.fill", hexColor: "#01D175", kind: .income, sortOrder: 0),
        TransactionCategory(name: "Freelance", symbolName: "laptopcomputer", hexColor: "#14B8A6", kind: .income, sortOrder: 1),
        TransactionCategory(name: "Investments", symbolName: "chart.line.uptrend.xyaxis", hexColor: "#3B82F6", kind: .income, sortOrder: 2),
        TransactionCategory(name: "Housing & Rent", symbolName: "house.fill", hexColor: "#6366F1", kind: .expense, sortOrder: 3),
        TransactionCategory(name: "Groceries", symbolName: "cart.fill", hexColor: "#10B981", kind: .expense, sortOrder: 4),
        TransactionCategory(name: "Dining & Coffee", symbolName: "fork.knife", hexColor: "#F59E0B", kind: .expense, sortOrder: 5),
        TransactionCategory(name: "Transport", symbolName: "car.fill", hexColor: "#3B82F6", kind: .expense, sortOrder: 6),
        TransactionCategory(name: "Utilities", symbolName: "bolt.fill", hexColor: "#8B5CF6", kind: .expense, sortOrder: 7),
        TransactionCategory(name: "Subscriptions", symbolName: "repeat", hexColor: "#EC4899", kind: .expense, sortOrder: 8),
        TransactionCategory(name: "Healthcare", symbolName: "cross.case.fill", hexColor: "#EF4444", kind: .expense, sortOrder: 9),
        TransactionCategory(name: "Shopping", symbolName: "bag.fill", hexColor: "#0EA5E9", kind: .expense, sortOrder: 10)
    ]
}

public struct Transaction: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var amount: Decimal
    public var type: TransactionType
    public var category: TransactionCategory
    public var occurredAt: Date
    public var paymentMethod: PaymentMethod
    public var notes: String
    public var syncStatus: SyncStatus
    public var syncVersion: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Decimal,
        type: TransactionType,
        category: TransactionCategory,
        occurredAt: Date = Date(),
        paymentMethod: PaymentMethod = .card,
        notes: String = "",
        syncStatus: SyncStatus = .pendingUpload,
        syncVersion: Int = 1,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.type = type
        self.category = category
        self.occurredAt = occurredAt
        self.paymentMethod = paymentMethod
        self.notes = notes
        self.syncStatus = syncStatus
        self.syncVersion = syncVersion
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var signedAmount: Decimal { type == .income ? amount : -amount }
}

public enum TransactionSortOrder: String, CaseIterable, Sendable {
    case newestFirst
    case oldestFirst
    case highestAmount
    case lowestAmount

    public var title: String {
        switch self {
        case .newestFirst: return "Newest First"
        case .oldestFirst: return "Oldest First"
        case .highestAmount: return "Highest Amount"
        case .lowestAmount: return "Lowest Amount"
        }
    }
}

public struct TransactionFilter: Equatable, Sendable {
    public var searchText: String
    public var type: TransactionType?
    public var categoryID: UUID?
    public var paymentMethod: PaymentMethod?
    public var sortOrder: TransactionSortOrder

    public init(
        searchText: String = "",
        type: TransactionType? = nil,
        categoryID: UUID? = nil,
        paymentMethod: PaymentMethod? = nil,
        sortOrder: TransactionSortOrder = .newestFirst
    ) {
        self.searchText = searchText
        self.type = type
        self.categoryID = categoryID
        self.paymentMethod = paymentMethod
        self.sortOrder = sortOrder
    }
}

public struct Budget: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var limitAmount: Decimal
    public var month: Int
    public var year: Int
    public var alertThresholdPercent: Double
    public var category: TransactionCategory?
    public var syncStatus: SyncStatus
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        limitAmount: Decimal,
        month: Int,
        year: Int,
        alertThresholdPercent: Double = 0.80,
        category: TransactionCategory? = nil,
        syncStatus: SyncStatus = .pendingUpload,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.limitAmount = limitAmount
        self.month = month
        self.year = year
        self.alertThresholdPercent = alertThresholdPercent
        self.category = category
        self.syncStatus = syncStatus
        self.updatedAt = updatedAt
    }
}

public enum BudgetHealthState: String, Equatable, Sendable {
    case onTrack
    case approachingLimit
    case exceeded
}

public struct BudgetProgress: Identifiable, Equatable, Sendable {
    public let budget: Budget
    public let spentAmount: Decimal
    public var id: UUID { budget.id }

    public var remainingAmount: Decimal { budget.limitAmount - spentAmount }

    public var utilizationRatio: Double {
        guard budget.limitAmount > 0 else { return 0 }
        let ratio = NSDecimalNumber(decimal: spentAmount).doubleValue /
            NSDecimalNumber(decimal: budget.limitAmount).doubleValue
        return max(0, ratio)
    }

    public var healthState: BudgetHealthState {
        if utilizationRatio >= 1.0 { return .exceeded }
        if utilizationRatio >= budget.alertThresholdPercent { return .approachingLimit }
        return .onTrack
    }
}

public struct GoalContribution: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var amount: Decimal
    public var contributedAt: Date
    public var note: String

    public init(id: UUID = UUID(), amount: Decimal, contributedAt: Date = Date(), note: String = "") {
        self.id = id
        self.amount = amount
        self.contributedAt = contributedAt
        self.note = note
    }
}

public struct SavingsGoal: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var targetAmount: Decimal
    public var currentAmount: Decimal
    public var targetDate: Date
    public var symbolName: String
    public var notes: String
    public var contributions: [GoalContribution]
    public var syncStatus: SyncStatus
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        targetAmount: Decimal,
        currentAmount: Decimal = 0,
        targetDate: Date,
        symbolName: String = "shield.checkered",
        notes: String = "",
        contributions: [GoalContribution] = [],
        syncStatus: SyncStatus = .pendingUpload,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetAmount = targetAmount
        self.currentAmount = currentAmount
        self.targetDate = targetDate
        self.symbolName = symbolName
        self.notes = notes
        self.contributions = contributions
        self.syncStatus = syncStatus
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var progressRatio: Double {
        guard targetAmount > 0 else { return 0 }
        let ratio = NSDecimalNumber(decimal: currentAmount).doubleValue /
            NSDecimalNumber(decimal: targetAmount).doubleValue
        return min(max(ratio, 0), 1)
    }

    public var remainingAmount: Decimal { max(0, targetAmount - currentAmount) }
    public var isCompleted: Bool { targetAmount > 0 && currentAmount >= targetAmount }
}

public enum InsightSeverity: String, Codable, Sendable {
    case positive
    case advisory
    case warning
}

public struct AIInsight: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var summary: String
    public var recommendation: String
    public var severity: InsightSeverity
    public var categoryTag: String
    public var generatedAt: Date
    public var monthKey: String
    public var isDismissed: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        summary: String,
        recommendation: String,
        severity: InsightSeverity,
        categoryTag: String,
        generatedAt: Date = Date(),
        monthKey: String,
        isDismissed: Bool = false
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.recommendation = recommendation
        self.severity = severity
        self.categoryTag = categoryTag
        self.generatedAt = generatedAt
        self.monthKey = monthKey
        self.isDismissed = isDismissed
    }
}

public struct AIInsightsBundle: Equatable, Codable, Sendable {
    public let monthlySummary: String
    public let insights: [AIInsight]
    public let sourceDescription: String
    public let generatedAt: Date
}

public enum AnalyticsTimeframe: Int, CaseIterable, Sendable {
    case weekly = 0
    case monthly = 1
    case yearly = 2
    case custom = 3

    public var title: String {
        switch self {
        case .weekly: return "Week"
        case .monthly: return "Month"
        case .yearly: return "Year"
        case .custom: return "Custom"
        }
    }
}

public struct CategorySpendingTotal: Identifiable, Equatable, Sendable {
    public let category: TransactionCategory
    public let amount: Decimal
    public let percentage: Double
    public var id: UUID { category.id }
}

public struct CashFlowPoint: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let label: String
    public let date: Date
    public let income: Decimal
    public let expenses: Decimal

    public var netSavings: Decimal { income - expenses }

    public init(id: UUID = UUID(), label: String, date: Date, income: Decimal, expenses: Decimal) {
        self.id = id
        self.label = label
        self.date = date
        self.income = income
        self.expenses = expenses
    }
}

public struct AnalyticsReport: Equatable, Sendable {
    public let timeframe: AnalyticsTimeframe
    public let startDate: Date
    public let endDate: Date
    public let totalIncome: Decimal
    public let totalExpenses: Decimal
    public let netSavings: Decimal
    public let savingsRate: Double
    public let categoryBreakdown: [CategorySpendingTotal]
    public let cashFlowSeries: [CashFlowPoint]
}

// MARK: - Repository Protocols

public struct AuthSession: Equatable, Sendable {
    public let userID: UUID
    public let email: String
    public let expiresAt: Date
}

public protocol AuthRepositoryProtocol: Sendable {
    func currentSession() async -> AuthSession?
    func signUp(email: String, password: String, fullName: String) async throws -> AuthSession
    func signIn(email: String, password: String) async throws -> AuthSession
    func requestPasswordReset(email: String) async throws
    func logout() async throws
    func deleteAccount() async throws
}

public protocol FinanceRepositoryProtocol: Sendable {
    func fetchUserProfile() async throws -> UserProfile?
    func saveUserProfile(_ profile: UserProfile) async throws
    func fetchCategories() async throws -> [TransactionCategory]
    func saveCategory(_ category: TransactionCategory) async throws
    func seedDefaultCategoriesIfNeeded() async throws
    func fetchTransactions(filter: TransactionFilter?) async throws -> [Transaction]
    func saveTransaction(_ transaction: Transaction) async throws
    func deleteTransaction(id: UUID) async throws
    func fetchBudgets(month: Int, year: Int) async throws -> [Budget]
    func fetchAllBudgets() async throws -> [Budget]
    func saveBudget(_ budget: Budget) async throws
    func deleteBudget(id: UUID) async throws
    func fetchSavingsGoals() async throws -> [SavingsGoal]
    func saveSavingsGoal(_ goal: SavingsGoal) async throws
    func addContribution(_ contribution: GoalContribution, toGoalID goalID: UUID) async throws -> SavingsGoal
    func deleteSavingsGoal(id: UUID) async throws
    func syncPendingChanges() async throws -> Int
    func purgeAllLocalData() async throws
}

public protocol AIInsightsRepositoryProtocol: Sendable {
    func generateInsights(
        profile: UserProfile,
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date
    ) async throws -> AIInsightsBundle
    func fetchCachedInsights(monthKey: String) async throws -> [AIInsight]
    func dismissInsight(id: UUID) async throws
}
