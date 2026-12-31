//
//  FinanceRepository.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import CryptoKit
import Foundation
import SwiftData

public enum FinanceRepositoryError: Error, LocalizedError, Equatable {
    case invalidAmount
    case invalidTitle
    case entityNotFound

    public var errorDescription: String? {
        switch self {
        case .invalidAmount: return "Please enter a valid positive amount."
        case .invalidTitle: return "Please provide a non-empty title."
        case .entityNotFound: return "The requested financial record could not be found."
        }
    }
}

public enum AuthError: Error, LocalizedError, Equatable {
    case invalidEmail
    case weakPassword
    case invalidCredentials

    public var errorDescription: String? {
        switch self {
        case .invalidEmail: return "Please enter a valid email address."
        case .weakPassword: return "Password must be at least 8 characters and include letters and numbers."
        case .invalidCredentials: return "Email or password did not match our records."
        }
    }
}

public enum AIInsightsError: Error, LocalizedError, Equatable {
    case consentRequired
    public var errorDescription: String? {
        "Enable AI Financial Insights consent in Settings to analyze your ledger."
    }
}

@ModelActor
public actor SwiftDataFinanceRepository: FinanceRepositoryProtocol {
    private let networkClient: NetworkClientProtocol
    private let configuration: AppConfiguration

    public init(modelContainer: ModelContainer, networkClient: NetworkClientProtocol, configuration: AppConfiguration) {
        self.modelContainer = modelContainer
        let context = ModelContext(modelContainer)
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: context)
        self.networkClient = networkClient
        self.configuration = configuration
    }

    public func fetchUserProfile() async throws -> UserProfile? {
        try modelContext.fetch(FetchDescriptor<UserProfileRecord>()).first.map(DomainMappers.toDomain)
    }

    public func saveUserProfile(_ profile: UserProfile) async throws {
        let targetID = profile.id
        let descriptor = FetchDescriptor<UserProfileRecord>(predicate: #Predicate { $0.id == targetID })
        if let existing = try modelContext.fetch(descriptor).first {
            existing.email = profile.email
            existing.fullName = profile.fullName
            existing.currencyCode = profile.currencyCode
            existing.countryCode = profile.countryCode
            existing.monthlyIncomeTarget = profile.monthlyIncomeTarget
            existing.savingsTargetPercentage = profile.savingsTargetPercentage
            existing.appearancePreferenceRaw = profile.appearancePreference.rawValue
            existing.biometricLockEnabled = profile.biometricLockEnabled
            existing.aiDataConsentGranted = profile.aiDataConsentGranted
            existing.budgetThresholdsEnabled = profile.notificationPreferences.budgetThresholdsEnabled
            existing.overspendingAlertsEnabled = profile.notificationPreferences.overspendingAlertsEnabled
            existing.goalRemindersEnabled = profile.notificationPreferences.goalRemindersEnabled
            existing.monthlySummaryEnabled = profile.notificationPreferences.monthlySummaryEnabled
            existing.updatedAt = Date()
        } else {
            modelContext.insert(UserProfileRecord(
                id: profile.id, email: profile.email, fullName: profile.fullName,
                currencyCode: profile.currencyCode, countryCode: profile.countryCode,
                monthlyIncomeTarget: profile.monthlyIncomeTarget,
                savingsTargetPercentage: profile.savingsTargetPercentage,
                appearancePreferenceRaw: profile.appearancePreference.rawValue,
                biometricLockEnabled: profile.biometricLockEnabled,
                aiDataConsentGranted: profile.aiDataConsentGranted,
                budgetThresholdsEnabled: profile.notificationPreferences.budgetThresholdsEnabled,
                overspendingAlertsEnabled: profile.notificationPreferences.overspendingAlertsEnabled,
                goalRemindersEnabled: profile.notificationPreferences.goalRemindersEnabled,
                monthlySummaryEnabled: profile.notificationPreferences.monthlySummaryEnabled,
                createdAt: profile.createdAt, updatedAt: Date()
            ))
        }
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func seedDefaultCategoriesIfNeeded() async throws {
        let existing = try modelContext.fetch(FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { !$0.isDeleted }))
        guard existing.isEmpty else { return }
        for cat in TransactionCategory.defaults {
            modelContext.insert(TransactionCategoryRecord(
                id: cat.id, name: cat.name, symbolName: cat.symbolName,
                hexColor: cat.hexColor, kindRaw: cat.kind.rawValue,
                isCustom: cat.isCustom, sortOrder: cat.sortOrder
            ))
        }
        try modelContext.save()
    }

    public func fetchCategories() async throws -> [TransactionCategory] {
        let descriptor = FetchDescriptor<TransactionCategoryRecord>(
            predicate: #Predicate { !$0.isDeleted },
            sortBy: [SortDescriptor(\.sortOrder, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func saveCategory(_ category: TransactionCategory) async throws {
        let trimmed = category.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        let targetID = category.id
        if let existing = try modelContext.fetch(FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { $0.id == targetID })).first {
            existing.name = trimmed
            existing.symbolName = category.symbolName
            existing.hexColor = category.hexColor
            existing.kindRaw = category.kind.rawValue
            existing.updatedAt = Date()
        } else {
            modelContext.insert(TransactionCategoryRecord(
                id: category.id, name: trimmed, symbolName: category.symbolName,
                hexColor: category.hexColor, kindRaw: category.kind.rawValue,
                isCustom: category.isCustom, sortOrder: category.sortOrder
            ))
        }
        try modelContext.save()
    }

    public func fetchTransactions(filter: TransactionFilter? = nil) async throws -> [Transaction] {
        let descriptor = FetchDescriptor<TransactionRecord>(
            predicate: #Predicate { !$0.isDeleted },
            sortBy: [SortDescriptor(\.occurredAt, order: .reverse)]
        )
        var items = try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
        if let filter {
            if !filter.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let q = filter.searchText.lowercased()
                items = items.filter { $0.title.lowercased().contains(q) || $0.category.name.lowercased().contains(q) || $0.notes.lowercased().contains(q) }
            }
            if let type = filter.type { items = items.filter { $0.type == type } }
            if let catID = filter.categoryID { items = items.filter { $0.category.id == catID } }
            if let method = filter.paymentMethod { items = items.filter { $0.paymentMethod == method } }
            switch filter.sortOrder {
            case .newestFirst: items.sort { $0.occurredAt > $1.occurredAt }
            case .oldestFirst: items.sort { $0.occurredAt < $1.occurredAt }
            case .highestAmount: items.sort { $0.amount > $1.amount }
            case .lowestAmount: items.sort { $0.amount < $1.amount }
            }
        }
        return items
    }

    public func saveTransaction(_ transaction: Transaction) async throws {
        let cleanTitle = transaction.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        guard transaction.amount > 0 else { throw FinanceRepositoryError.invalidAmount }

        let catID = transaction.category.id
        var catRecord = try modelContext.fetch(FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { $0.id == catID })).first
        if catRecord == nil {
            let created = TransactionCategoryRecord(
                id: transaction.category.id, name: transaction.category.name, symbolName: transaction.category.symbolName,
                hexColor: transaction.category.hexColor, kindRaw: transaction.category.kind.rawValue,
                isCustom: transaction.category.isCustom, sortOrder: transaction.category.sortOrder
            )
            modelContext.insert(created)
            catRecord = created
        }

        let targetID = transaction.id
        if let existing = try modelContext.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.id == targetID })).first {
            existing.title = cleanTitle
            existing.amount = transaction.amount
            existing.typeRaw = transaction.type.rawValue
            existing.category = catRecord
            existing.occurredAt = transaction.occurredAt
            existing.paymentMethodRaw = transaction.paymentMethod.rawValue
            existing.notes = transaction.notes
            existing.syncStatusRaw = SyncStatus.pendingUpload.rawValue
            existing.syncVersion += 1
            existing.updatedAt = Date()
        } else {
            modelContext.insert(TransactionRecord(
                id: transaction.id, title: cleanTitle, amount: transaction.amount,
                typeRaw: transaction.type.rawValue, category: catRecord, occurredAt: transaction.occurredAt,
                paymentMethodRaw: transaction.paymentMethod.rawValue, notes: transaction.notes,
                syncStatusRaw: SyncStatus.pendingUpload.rawValue, syncVersion: transaction.syncVersion,
                createdAt: transaction.createdAt, updatedAt: Date()
            ))
        }
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func deleteTransaction(id: UUID) async throws {
        guard let existing = try modelContext.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.id == id })).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        existing.isDeleted = true
        existing.syncStatusRaw = SyncStatus.pendingDelete.rawValue
        existing.syncVersion += 1
        existing.updatedAt = Date()
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func fetchBudgets(month: Int, year: Int) async throws -> [Budget] {
        let descriptor = FetchDescriptor<BudgetRecord>(predicate: #Predicate { !$0.isDeleted && $0.month == month && $0.year == year })
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func fetchAllBudgets() async throws -> [Budget] {
        try modelContext.fetch(FetchDescriptor<BudgetRecord>(predicate: #Predicate { !$0.isDeleted })).map(DomainMappers.toDomain)
    }

    public func saveBudget(_ budget: Budget) async throws {
        let cleanName = budget.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        guard budget.limitAmount > 0 else { throw FinanceRepositoryError.invalidAmount }

        var catRecord: TransactionCategoryRecord?
        if let cat = budget.category {
            let catID = cat.id
            catRecord = try modelContext.fetch(FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { $0.id == catID })).first
        }

        let targetID = budget.id
        if let existing = try modelContext.fetch(FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.id == targetID })).first {
            existing.name = cleanName
            existing.limitAmount = budget.limitAmount
            existing.month = budget.month
            existing.year = budget.year
            existing.alertThresholdPercent = budget.alertThresholdPercent
            existing.category = catRecord
            existing.syncStatusRaw = SyncStatus.pendingUpload.rawValue
            existing.updatedAt = Date()
        } else {
            modelContext.insert(BudgetRecord(
                id: budget.id, name: cleanName, limitAmount: budget.limitAmount,
                month: budget.month, year: budget.year, alertThresholdPercent: budget.alertThresholdPercent,
                category: catRecord, syncStatusRaw: SyncStatus.pendingUpload.rawValue
            ))
        }
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func deleteBudget(id: UUID) async throws {
        guard let existing = try modelContext.fetch(FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.id == id })).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        existing.isDeleted = true
        existing.syncStatusRaw = SyncStatus.pendingDelete.rawValue
        existing.updatedAt = Date()
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func fetchSavingsGoals() async throws -> [SavingsGoal] {
        let descriptor = FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { !$0.isDeleted }, sortBy: [SortDescriptor(\.targetDate, order: .forward)])
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func saveSavingsGoal(_ goal: SavingsGoal) async throws {
        let cleanTitle = goal.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        guard goal.targetAmount > 0 else { throw FinanceRepositoryError.invalidAmount }

        let targetID = goal.id
        if let existing = try modelContext.fetch(FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { $0.id == targetID })).first {
            existing.title = cleanTitle
            existing.targetAmount = goal.targetAmount
            existing.currentAmount = goal.currentAmount
            existing.targetDate = goal.targetDate
            existing.symbolName = goal.symbolName
            existing.notes = goal.notes
            existing.syncStatusRaw = SyncStatus.pendingUpload.rawValue
            existing.updatedAt = Date()
        } else {
            modelContext.insert(SavingsGoalRecord(
                id: goal.id, title: cleanTitle, targetAmount: goal.targetAmount,
                currentAmount: goal.currentAmount, targetDate: goal.targetDate,
                symbolName: goal.symbolName, notes: goal.notes,
                syncStatusRaw: SyncStatus.pendingUpload.rawValue, createdAt: goal.createdAt, updatedAt: Date()
            ))
        }
        try modelContext.save()
    }

    public func addContribution(_ contribution: GoalContribution, toGoalID goalID: UUID) async throws -> SavingsGoal {
        guard contribution.amount > 0 else { throw FinanceRepositoryError.invalidAmount }
        guard let goalRecord = try modelContext.fetch(FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { $0.id == goalID })).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        let rec = GoalContributionRecord(id: contribution.id, amount: contribution.amount, contributedAt: contribution.contributedAt, note: contribution.note, goal: goalRecord)
        modelContext.insert(rec)
        goalRecord.contributions.append(rec)
        goalRecord.currentAmount += contribution.amount
        goalRecord.syncStatusRaw = SyncStatus.pendingUpload.rawValue
        goalRecord.updatedAt = Date()
        try modelContext.save()
        return DomainMappers.toDomain(goalRecord)
    }

    public func deleteSavingsGoal(id: UUID) async throws {
        guard let existing = try modelContext.fetch(FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { $0.id == id })).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        existing.isDeleted = true
        existing.syncStatusRaw = SyncStatus.pendingDelete.rawValue
        existing.updatedAt = Date()
        try modelContext.save()
    }

    public func syncPendingChanges() async throws -> Int {
        guard configuration.isRemoteBackendConfigured else { return 0 }
        let pending = try modelContext.fetch(FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.syncStatusRaw != "synced" }))
        guard !pending.isEmpty else { return 0 }

        struct PushPayload: Encodable {
            struct DTO: Encodable {
                let id: UUID; let title: String; let amount: Decimal; let type: String
                let occurredAt: Date; let paymentMethod: String; let notes: String; let syncVersion: Int; let isDeleted: Bool
            }
            let transactions: [DTO]
        }
        struct PushResponse: Decodable { let reconciledCount: Int }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let body = try encoder.encode(PushPayload(transactions: pending.map {
            PushPayload.DTO(id: $0.id, title: $0.title, amount: $0.amount, type: $0.typeRaw,
                            occurredAt: $0.occurredAt, paymentMethod: $0.paymentMethodRaw,
                            notes: $0.notes, syncVersion: $0.syncVersion, isDeleted: $0.isDeleted)
        }))
        let response = try await networkClient.send(APIRequest(path: "/rest/v1/sync/push", method: "POST", body: body, requiresAuth: true), responseType: PushResponse.self)
        for tx in pending { tx.syncStatusRaw = SyncStatus.synced.rawValue }
        try modelContext.save()
        return response.reconciledCount
    }

    public func purgeAllLocalData() async throws {
        try modelContext.delete(model: TransactionRecord.self)
        try modelContext.delete(model: BudgetRecord.self)
        try modelContext.delete(model: GoalContributionRecord.self)
        try modelContext.delete(model: SavingsGoalRecord.self)
        try modelContext.delete(model: TransactionCategoryRecord.self)
        try modelContext.delete(model: AIInsightRecord.self)
        try modelContext.delete(model: UserProfileRecord.self)
        try modelContext.save()
    }

    private func refreshWidgetSnapshot() async throws {
        let profile = try await fetchUserProfile()
        let transactions = try await fetchTransactions()
        let cal = Calendar.current
        let now = Date()
        let budgets = try await fetchBudgets(month: cal.component(.month, from: now), year: cal.component(.year, from: now))
        let goals = try await fetchSavingsGoals()
        let snapshot = DashboardSummaryUseCase(calendar: cal).computeSnapshot(transactions: transactions, budgets: budgets, goals: goals, referenceDate: now)
        WidgetSnapshotStore.save(
            WidgetFinancialSnapshot(
                availableBalance: snapshot.totalAvailableBalance,
                monthlyExpenses: snapshot.monthlyExpenses,
                budgetUtilization: snapshot.overallBudgetUtilization,
                currencyCode: profile?.currencyCode ?? "INR"
            ),
            appGroup: configuration.appGroupIdentifier
        )
    }
}

public actor AuthRepository: AuthRepositoryProtocol {
    private let keychain: KeychainStoring
    private let networkClient: NetworkClientProtocol
    private let configuration: AppConfiguration
    private let financeRepository: FinanceRepositoryProtocol

    public init(keychain: KeychainStoring, networkClient: NetworkClientProtocol, configuration: AppConfiguration, financeRepository: FinanceRepositoryProtocol) {
        self.keychain = keychain
        self.networkClient = networkClient
        self.configuration = configuration
        self.financeRepository = financeRepository
    }

    public func currentSession() async -> AuthSession? {
        guard let userIDRaw = try? keychain.read(forKey: KeychainKeys.activeUserID),
              let userID = UUID(uuidString: userIDRaw),
              let expiryRaw = try? keychain.read(forKey: KeychainKeys.sessionExpiry),
              let expiryTime = TimeInterval(expiryRaw) else { return nil }
        let expiryDate = Date(timeIntervalSince1970: expiryTime)
        guard expiryDate > Date() else { return nil }
        let profile = try? await financeRepository.fetchUserProfile()
        return AuthSession(userID: userID, email: profile?.email ?? "", expiresAt: expiryDate)
    }

    public func signUp(email: String, password: String, fullName: String) async throws -> AuthSession {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard InputValidator.isValidEmail(cleanEmail) else { throw AuthError.invalidEmail }
        guard InputValidator.isStrongPassword(password) else { throw AuthError.weakPassword }

        if configuration.isRemoteBackendConfigured {
            struct Payload: Encodable { let email: String; let password: String; let fullName: String }
            struct Response: Decodable {
                struct UserDTO: Decodable { let id: UUID; let email: String }
                let user: UserDTO; let accessToken: String; let refreshToken: String; let expiresIn: TimeInterval
            }
            let body = try JSONEncoder().encode(Payload(email: cleanEmail, password: password, fullName: fullName))
            let res = try await networkClient.send(APIRequest(path: "/auth/v1/signup", method: "POST", body: body, requiresAuth: false), responseType: Response.self)
            let expiry = Date().addingTimeInterval(res.expiresIn)
            try persistSession(userID: res.user.id, access: res.accessToken, refresh: res.refreshToken, expiry: expiry)
            return AuthSession(userID: res.user.id, email: cleanEmail, expiresAt: expiry)
        }

        let userID = UUID()
        try keychain.save("\(cleanEmail):\(hashPassword(password, salt: userID.uuidString))", forKey: KeychainKeys.localCredentialHash)
        let expiry = Date().addingTimeInterval(60 * 60 * 24 * 7)
        try persistSession(userID: userID, access: "local.\(UUID().uuidString)", refresh: "local.refresh.\(UUID().uuidString)", expiry: expiry)
        let displayName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        try await financeRepository.saveUserProfile(UserProfile(id: userID, email: cleanEmail, fullName: displayName.isEmpty ? "Ranjithkumar" : displayName))
        try await financeRepository.seedDefaultCategoriesIfNeeded()
        return AuthSession(userID: userID, email: cleanEmail, expiresAt: expiry)
    }

    public func signIn(email: String, password: String) async throws -> AuthSession {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard InputValidator.isValidEmail(cleanEmail) else { throw AuthError.invalidEmail }
        guard !password.isEmpty else { throw AuthError.invalidCredentials }

        if configuration.isRemoteBackendConfigured {
            struct Payload: Encodable { let email: String; let password: String }
            struct Response: Decodable {
                struct UserDTO: Decodable { let id: UUID; let email: String }
                let user: UserDTO; let accessToken: String; let refreshToken: String; let expiresIn: TimeInterval
            }
            let body = try JSONEncoder().encode(Payload(email: cleanEmail, password: password))
            let res = try await networkClient.send(APIRequest(path: "/auth/v1/token?grant_type=password", method: "POST", body: body, requiresAuth: false), responseType: Response.self)
            let expiry = Date().addingTimeInterval(res.expiresIn)
            try persistSession(userID: res.user.id, access: res.accessToken, refresh: res.refreshToken, expiry: expiry)
            return AuthSession(userID: res.user.id, email: cleanEmail, expiresAt: expiry)
        }

        guard let stored = try keychain.read(forKey: KeychainKeys.localCredentialHash),
              let profile = try await financeRepository.fetchUserProfile() else { throw AuthError.invalidCredentials }
        let parts = stored.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2, parts[0] == cleanEmail, parts[1] == hashPassword(password, salt: profile.id.uuidString) else {
            throw AuthError.invalidCredentials
        }
        let expiry = Date().addingTimeInterval(60 * 60 * 24 * 7)
        try persistSession(userID: profile.id, access: "local.\(UUID().uuidString)", refresh: "local.refresh.\(UUID().uuidString)", expiry: expiry)
        return AuthSession(userID: profile.id, email: cleanEmail, expiresAt: expiry)
    }

    public func requestPasswordReset(email: String) async throws {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard InputValidator.isValidEmail(cleanEmail) else { throw AuthError.invalidEmail }
        if configuration.isRemoteBackendConfigured {
            struct Payload: Encodable { let email: String }
            struct Resp: Decodable { let status: String? }
            let body = try JSONEncoder().encode(Payload(email: cleanEmail))
            _ = try await networkClient.send(APIRequest(path: "/auth/v1/recover", method: "POST", body: body, requiresAuth: false), responseType: Resp.self)
        }
    }

    public func logout() async throws {
        try keychain.delete(forKey: KeychainKeys.accessToken)
        try keychain.delete(forKey: KeychainKeys.refreshToken)
        try keychain.delete(forKey: KeychainKeys.sessionExpiry)
    }

    public func deleteAccount() async throws {
        try await logout()
        try keychain.delete(forKey: KeychainKeys.activeUserID)
        try keychain.delete(forKey: KeychainKeys.localCredentialHash)
        try await financeRepository.purgeAllLocalData()
    }

    private func persistSession(userID: UUID, access: String, refresh: String, expiry: Date) throws {
        try keychain.save(userID.uuidString, forKey: KeychainKeys.activeUserID)
        try keychain.save(access, forKey: KeychainKeys.accessToken)
        try keychain.save(refresh, forKey: KeychainKeys.refreshToken)
        try keychain.save(String(expiry.timeIntervalSince1970), forKey: KeychainKeys.sessionExpiry)
    }

    private func hashPassword(_ password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data("\(salt):\(password)".utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

@ModelActor
public actor AIInsightsRepository: AIInsightsRepositoryProtocol {
    private let networkClient: NetworkClientProtocol
    private let configuration: AppConfiguration
    private let engine = LocalFinancialInsightEngine()

    public init(modelContainer: ModelContainer, networkClient: NetworkClientProtocol, configuration: AppConfiguration) {
        self.modelContainer = modelContainer
        let context = ModelContext(modelContainer)
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: context)
        self.networkClient = networkClient
        self.configuration = configuration
    }

    public func generateInsights(
        profile: UserProfile, transactions: [Transaction], budgets: [Budget], goals: [SavingsGoal], referenceDate: Date = Date()
    ) async throws -> AIInsightsBundle {
        guard profile.aiDataConsentGranted else { throw AIInsightsError.consentRequired }
        let monthKey = VeyraDateFormatter.monthKey(for: referenceDate)

        if configuration.isRemoteBackendConfigured {
            do {
                let snapshot = DashboardSummaryUseCase().computeSnapshot(transactions: transactions, budgets: budgets, goals: goals, referenceDate: referenceDate)
                struct Req: Encodable { let currencyCode: String; let totalIncome: Decimal; let totalExpenses: Decimal }
                struct Resp: Decodable {
                    struct Item: Decodable { let id: UUID; let title: String; let summary: String; let recommendation: String; let severity: String; let categoryTag: String }
                    let monthlySummary: String; let insights: [Item]
                }
                let body = try JSONEncoder().encode(Req(currencyCode: profile.currencyCode, totalIncome: snapshot.monthlyIncome, totalExpenses: snapshot.monthlyExpenses))
                let res = try await networkClient.send(APIRequest(path: "/functions/v1/ai-insights", method: "POST", body: body, requiresAuth: true), responseType: Resp.self)
                let items = res.insights.map {
                    AIInsight(id: $0.id, title: $0.title, summary: $0.summary, recommendation: $0.recommendation,
                              severity: InsightSeverity(rawValue: $0.severity) ?? .advisory, categoryTag: $0.categoryTag,
                              generatedAt: referenceDate, monthKey: monthKey)
                }
                try cacheInsights(items, monthKey: monthKey)
                return AIInsightsBundle(monthlySummary: res.monthlySummary, insights: items, sourceDescription: "VEYRA Cloud Intelligence", generatedAt: referenceDate)
            } catch {
                PrivacyLogger.warning("Remote AI insights unavailable; using on-device ledger analysis.")
            }
        }

        let local = engine.analyze(profile: profile, transactions: transactions, budgets: budgets, goals: goals, referenceDate: referenceDate)
        try cacheInsights(local.insights, monthKey: monthKey)
        return local
    }

    public func fetchCachedInsights(monthKey: String) async throws -> [AIInsight] {
        let descriptor = FetchDescriptor<AIInsightRecord>(predicate: #Predicate { $0.monthKey == monthKey && !$0.isDismissed }, sortBy: [SortDescriptor(\.generatedAt, order: .reverse)])
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func dismissInsight(id: UUID) async throws {
        if let record = try modelContext.fetch(FetchDescriptor<AIInsightRecord>(predicate: #Predicate { $0.id == id })).first {
            record.isDismissed = true
            try modelContext.save()
        }
    }

    private func cacheInsights(_ insights: [AIInsight], monthKey: String) throws {
        for item in try modelContext.fetch(FetchDescriptor<AIInsightRecord>(predicate: #Predicate { $0.monthKey == monthKey })) {
            modelContext.delete(item)
        }
        for insight in insights {
            modelContext.insert(AIInsightRecord(
                id: insight.id, title: insight.title, summary: insight.summary, recommendation: insight.recommendation,
                severityRaw: insight.severity.rawValue, categoryTag: insight.categoryTag,
                generatedAt: insight.generatedAt, monthKey: insight.monthKey, isDismissed: insight.isDismissed
            ))
        }
        try modelContext.save()
    }
}

public enum PreviewDataSeeder {
    public static func seedDemoPortfolio(into repository: FinanceRepositoryProtocol, profile: UserProfile) async throws {
        try await repository.seedDefaultCategoriesIfNeeded()
        let categories = try await repository.fetchCategories()
        func cat(_ name: String, kind: TransactionType) -> TransactionCategory {
            categories.first(where: { $0.name == name }) ?? TransactionCategory(name: name, symbolName: "tag.fill", hexColor: "#01D175", kind: kind)
        }
        let cal = Calendar.current
        let now = Date()
        let month = cal.component(.month, from: now)
        let year = cal.component(.year, from: now)
        func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now) ?? now }

        let income = profile.monthlyIncomeTarget > 0 ? profile.monthlyIncomeTarget : Decimal(120000)
        let txs = [
            Transaction(title: "Monthly Salary", amount: income, type: .income, category: cat("Salary", kind: .income), occurredAt: daysAgo(12), paymentMethod: .bankTransfer),
            Transaction(title: "Advisory Consulting", amount: 18500, type: .income, category: cat("Freelance", kind: .income), occurredAt: daysAgo(7), paymentMethod: .bankTransfer),
            Transaction(title: "Apartment Rent", amount: 28000, type: .expense, category: cat("Housing & Rent", kind: .expense), occurredAt: daysAgo(10), paymentMethod: .bankTransfer),
            Transaction(title: "Fresh Market Groceries", amount: 6450, type: .expense, category: cat("Groceries", kind: .expense), occurredAt: daysAgo(5), paymentMethod: .upi),
            Transaction(title: "Artisan Coffee & Lunch", amount: 1850, type: .expense, category: cat("Dining & Coffee", kind: .expense), occurredAt: daysAgo(3), paymentMethod: .card),
            Transaction(title: "Metro & Fuel", amount: 3200, type: .expense, category: cat("Transport", kind: .expense), occurredAt: daysAgo(4), paymentMethod: .card)
        ]
        for tx in txs { try await repository.saveTransaction(tx) }
        try await repository.saveBudget(Budget(name: "Overall Monthly Budget", limitAmount: 65000, month: month, year: year))
        try await repository.saveBudget(Budget(name: "Dining & Coffee", limitAmount: 4500, month: month, year: year, category: cat("Dining & Coffee", kind: .expense)))
        try await repository.saveSavingsGoal(SavingsGoal(title: "Emergency Reserve", targetAmount: 300000, currentAmount: 145000, targetDate: cal.date(byAdding: .month, value: 8, to: now) ?? now))
    }
}
