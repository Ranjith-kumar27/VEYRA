//
//  SwiftDataFinanceRepository.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import SwiftData

public enum FinanceRepositoryError: Error, LocalizedError, Equatable {
    case invalidAmount
    case invalidTitle
    case entityNotFound

    public var errorDescription: String? {
        switch self {
        case .invalidAmount:
            return "Please enter a valid positive amount."
        case .invalidTitle:
            return "Please provide a non-empty title."
        case .entityNotFound:
            return "The requested financial record could not be found."
        }
    }
}

@ModelActor
public actor SwiftDataFinanceRepository: FinanceRepositoryProtocol {
    private let networkClient: NetworkClientProtocol
    private let configuration: AppConfiguration

    public init(
        modelContainer: ModelContainer,
        networkClient: NetworkClientProtocol,
        configuration: AppConfiguration
    ) {
        self.modelContainer = modelContainer
        let context = ModelContext(modelContainer)
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: context)
        self.networkClient = networkClient
        self.configuration = configuration
    }

    // MARK: - Profile

    public func fetchUserProfile() async throws -> UserProfile? {
        let descriptor = FetchDescriptor<UserProfileRecord>()
        let records = try modelContext.fetch(descriptor)
        return records.first.map(DomainMappers.toDomain)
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
            let record = UserProfileRecord(
                id: profile.id,
                email: profile.email,
                fullName: profile.fullName,
                currencyCode: profile.currencyCode,
                countryCode: profile.countryCode,
                monthlyIncomeTarget: profile.monthlyIncomeTarget,
                savingsTargetPercentage: profile.savingsTargetPercentage,
                appearancePreferenceRaw: profile.appearancePreference.rawValue,
                biometricLockEnabled: profile.biometricLockEnabled,
                aiDataConsentGranted: profile.aiDataConsentGranted,
                budgetThresholdsEnabled: profile.notificationPreferences.budgetThresholdsEnabled,
                overspendingAlertsEnabled: profile.notificationPreferences.overspendingAlertsEnabled,
                goalRemindersEnabled: profile.notificationPreferences.goalRemindersEnabled,
                monthlySummaryEnabled: profile.notificationPreferences.monthlySummaryEnabled,
                createdAt: profile.createdAt,
                updatedAt: Date()
            )
            modelContext.insert(record)
        }
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    // MARK: - Categories

    public func seedDefaultCategoriesIfNeeded() async throws {
        let descriptor = FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { !$0.isDeleted })
        let existing = try modelContext.fetch(descriptor)
        guard existing.isEmpty else { return }

        for category in TransactionCategory.defaults {
            let record = TransactionCategoryRecord(
                id: category.id,
                name: category.name,
                symbolName: category.symbolName,
                hexColor: category.hexColor,
                kindRaw: category.kind.rawValue,
                isCustom: category.isCustom,
                sortOrder: category.sortOrder
            )
            modelContext.insert(record)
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
        let descriptor = FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { $0.id == targetID })
        if let existing = try modelContext.fetch(descriptor).first {
            existing.name = trimmed
            existing.symbolName = category.symbolName
            existing.hexColor = category.hexColor
            existing.kindRaw = category.kind.rawValue
            existing.isCustom = category.isCustom
            existing.sortOrder = category.sortOrder
            existing.updatedAt = Date()
        } else {
            let record = TransactionCategoryRecord(
                id: category.id,
                name: trimmed,
                symbolName: category.symbolName,
                hexColor: category.hexColor,
                kindRaw: category.kind.rawValue,
                isCustom: category.isCustom,
                sortOrder: category.sortOrder
            )
            modelContext.insert(record)
        }
        try modelContext.save()
    }

    // MARK: - Transactions

    public func fetchTransactions(filter: TransactionFilter? = nil) async throws -> [Transaction] {
        let descriptor = FetchDescriptor<TransactionRecord>(
            predicate: #Predicate { !$0.isDeleted },
            sortBy: [SortDescriptor(\.occurredAt, order: .reverse)]
        )
        var items = try modelContext.fetch(descriptor).map(DomainMappers.toDomain)

        if let filter {
            if !filter.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let query = filter.searchText.lowercased()
                items = items.filter {
                    $0.title.lowercased().contains(query) ||
                    $0.category.name.lowercased().contains(query) ||
                    $0.notes.lowercased().contains(query)
                }
            }
            if let type = filter.type {
                items = items.filter { $0.type == type }
            }
            if let categoryID = filter.categoryID {
                items = items.filter { $0.category.id == categoryID }
            }
            if let method = filter.paymentMethod {
                items = items.filter { $0.paymentMethod == method }
            }
            if let start = filter.startDate {
                items = items.filter { $0.occurredAt >= start }
            }
            if let end = filter.endDate {
                items = items.filter { $0.occurredAt <= end }
            }

            switch filter.sortOrder {
            case .newestFirst:
                items.sort { $0.occurredAt > $1.occurredAt }
            case .oldestFirst:
                items.sort { $0.occurredAt < $1.occurredAt }
            case .highestAmount:
                items.sort { $0.amount > $1.amount }
            case .lowestAmount:
                items.sort { $0.amount < $1.amount }
            }
        }
        return items
    }

    public func saveTransaction(_ transaction: Transaction) async throws {
        let trimmedTitle = transaction.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        guard transaction.amount > 0 else { throw FinanceRepositoryError.invalidAmount }

        let catID = transaction.category.id
        let catDescriptor = FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { $0.id == catID })
        var categoryRecord = try modelContext.fetch(catDescriptor).first
        if categoryRecord == nil {
            let newCat = TransactionCategoryRecord(
                id: transaction.category.id,
                name: transaction.category.name,
                symbolName: transaction.category.symbolName,
                hexColor: transaction.category.hexColor,
                kindRaw: transaction.category.kind.rawValue,
                isCustom: transaction.category.isCustom,
                sortOrder: transaction.category.sortOrder
            )
            modelContext.insert(newCat)
            categoryRecord = newCat
        }

        let targetID = transaction.id
        let txDescriptor = FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.id == targetID })
        if let existing = try modelContext.fetch(txDescriptor).first {
            existing.title = trimmedTitle
            existing.amount = transaction.amount
            existing.typeRaw = transaction.type.rawValue
            existing.category = categoryRecord
            existing.occurredAt = transaction.occurredAt
            existing.paymentMethodRaw = transaction.paymentMethod.rawValue
            existing.notes = transaction.notes
            existing.syncStatusRaw = SyncStatus.pendingUpload.rawValue
            existing.syncVersion += 1
            existing.updatedAt = Date()
        } else {
            let record = TransactionRecord(
                id: transaction.id,
                title: trimmedTitle,
                amount: transaction.amount,
                typeRaw: transaction.type.rawValue,
                category: categoryRecord,
                occurredAt: transaction.occurredAt,
                paymentMethodRaw: transaction.paymentMethod.rawValue,
                notes: transaction.notes,
                syncStatusRaw: SyncStatus.pendingUpload.rawValue,
                syncVersion: transaction.syncVersion,
                isDeleted: false,
                createdAt: transaction.createdAt,
                updatedAt: Date()
            )
            modelContext.insert(record)
        }

        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func deleteTransaction(id: UUID) async throws {
        let descriptor = FetchDescriptor<TransactionRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try modelContext.fetch(descriptor).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        existing.isDeleted = true
        existing.syncStatusRaw = SyncStatus.pendingDelete.rawValue
        existing.syncVersion += 1
        existing.updatedAt = Date()
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    // MARK: - Budgets

    public func fetchBudgets(month: Int, year: Int) async throws -> [Budget] {
        let descriptor = FetchDescriptor<BudgetRecord>(
            predicate: #Predicate { !$0.isDeleted && $0.month == month && $0.year == year }
        )
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func fetchAllBudgets() async throws -> [Budget] {
        let descriptor = FetchDescriptor<BudgetRecord>(predicate: #Predicate { !$0.isDeleted })
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func saveBudget(_ budget: Budget) async throws {
        let trimmedName = budget.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        guard budget.limitAmount > 0 else { throw FinanceRepositoryError.invalidAmount }

        var categoryRecord: TransactionCategoryRecord?
        if let cat = budget.category {
            let catID = cat.id
            let catDescriptor = FetchDescriptor<TransactionCategoryRecord>(predicate: #Predicate { $0.id == catID })
            categoryRecord = try modelContext.fetch(catDescriptor).first
        }

        let targetID = budget.id
        let descriptor = FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.id == targetID })
        if let existing = try modelContext.fetch(descriptor).first {
            existing.name = trimmedName
            existing.limitAmount = budget.limitAmount
            existing.month = budget.month
            existing.year = budget.year
            existing.alertThresholdPercent = budget.alertThresholdPercent
            existing.category = categoryRecord
            existing.syncStatusRaw = SyncStatus.pendingUpload.rawValue
            existing.updatedAt = Date()
        } else {
            let record = BudgetRecord(
                id: budget.id,
                name: trimmedName,
                limitAmount: budget.limitAmount,
                month: budget.month,
                year: budget.year,
                alertThresholdPercent: budget.alertThresholdPercent,
                category: categoryRecord,
                syncStatusRaw: SyncStatus.pendingUpload.rawValue
            )
            modelContext.insert(record)
        }
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    public func deleteBudget(id: UUID) async throws {
        let descriptor = FetchDescriptor<BudgetRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try modelContext.fetch(descriptor).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        existing.isDeleted = true
        existing.syncStatusRaw = SyncStatus.pendingDelete.rawValue
        existing.updatedAt = Date()
        try modelContext.save()
        try await refreshWidgetSnapshot()
    }

    // MARK: - Savings Goals

    public func fetchSavingsGoals() async throws -> [SavingsGoal] {
        let descriptor = FetchDescriptor<SavingsGoalRecord>(
            predicate: #Predicate { !$0.isDeleted },
            sortBy: [SortDescriptor(\.targetDate, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func saveSavingsGoal(_ goal: SavingsGoal) async throws {
        let trimmed = goal.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw FinanceRepositoryError.invalidTitle }
        guard goal.targetAmount > 0 else { throw FinanceRepositoryError.invalidAmount }

        let targetID = goal.id
        let descriptor = FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { $0.id == targetID })
        if let existing = try modelContext.fetch(descriptor).first {
            existing.title = trimmed
            existing.targetAmount = goal.targetAmount
            existing.currentAmount = goal.currentAmount
            existing.targetDate = goal.targetDate
            existing.symbolName = goal.symbolName
            existing.notes = goal.notes
            existing.syncStatusRaw = SyncStatus.pendingUpload.rawValue
            existing.updatedAt = Date()
        } else {
            let record = SavingsGoalRecord(
                id: goal.id,
                title: trimmed,
                targetAmount: goal.targetAmount,
                currentAmount: goal.currentAmount,
                targetDate: goal.targetDate,
                symbolName: goal.symbolName,
                notes: goal.notes,
                syncStatusRaw: SyncStatus.pendingUpload.rawValue,
                createdAt: goal.createdAt,
                updatedAt: Date()
            )
            modelContext.insert(record)
        }
        try modelContext.save()
    }

    public func addContribution(_ contribution: GoalContribution, toGoalID goalID: UUID) async throws -> SavingsGoal {
        guard contribution.amount > 0 else { throw FinanceRepositoryError.invalidAmount }
        let descriptor = FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { $0.id == goalID })
        guard let goalRecord = try modelContext.fetch(descriptor).first else {
            throw FinanceRepositoryError.entityNotFound
        }

        let contributionRecord = GoalContributionRecord(
            id: contribution.id,
            amount: contribution.amount,
            contributedAt: contribution.contributedAt,
            note: contribution.note,
            goal: goalRecord
        )
        modelContext.insert(contributionRecord)
        goalRecord.contributions.append(contributionRecord)
        goalRecord.currentAmount += contribution.amount
        goalRecord.syncStatusRaw = SyncStatus.pendingUpload.rawValue
        goalRecord.updatedAt = Date()
        try modelContext.save()
        return DomainMappers.toDomain(goalRecord)
    }

    public func deleteSavingsGoal(id: UUID) async throws {
        let descriptor = FetchDescriptor<SavingsGoalRecord>(predicate: #Predicate { $0.id == id })
        guard let existing = try modelContext.fetch(descriptor).first else {
            throw FinanceRepositoryError.entityNotFound
        }
        existing.isDeleted = true
        existing.syncStatusRaw = SyncStatus.pendingDelete.rawValue
        existing.updatedAt = Date()
        try modelContext.save()
    }

    // MARK: - Sync & Purge

    public func syncPendingChanges() async throws -> Int {
        guard configuration.isRemoteBackendConfigured else {
            return 0
        }

        let pendingTxDescriptor = FetchDescriptor<TransactionRecord>(
            predicate: #Predicate { $0.syncStatusRaw != "synced" }
        )
        let pendingTxs = try modelContext.fetch(pendingTxDescriptor)
        guard !pendingTxs.isEmpty else { return 0 }

        struct SyncPushPayload: Encodable {
            struct TxDTO: Encodable {
                let id: UUID
                let title: String
                let amount: Decimal
                let type: String
                let occurredAt: Date
                let paymentMethod: String
                let notes: String
                let syncVersion: Int
                let isDeleted: Bool
                let updatedAt: Date
            }
            let transactions: [TxDTO]
        }

        struct SyncPushResponse: Decodable {
            let reconciledCount: Int
        }

        let payload = SyncPushPayload(transactions: pendingTxs.map {
            SyncPushPayload.TxDTO(
                id: $0.id,
                title: $0.title,
                amount: $0.amount,
                type: $0.typeRaw,
                occurredAt: $0.occurredAt,
                paymentMethod: $0.paymentMethodRaw,
                notes: $0.notes,
                syncVersion: $0.syncVersion,
                isDeleted: $0.isDeleted,
                updatedAt: $0.updatedAt
            )
        })

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let body = try encoder.encode(payload)
        let request = APIRequest(path: "/rest/v1/sync/push", method: "POST", body: body, requiresAuth: true)
        let response = try await networkClient.send(request, responseType: SyncPushResponse.self)

        for tx in pendingTxs {
            tx.syncStatusRaw = SyncStatus.synced.rawValue
        }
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

    // MARK: - Private Widget Sync

    private func refreshWidgetSnapshot() async throws {
        let profile = try await fetchUserProfile()
        let transactions = try await fetchTransactions()
        let calendar = Calendar.current
        let month = calendar.component(.month, from: Date())
        let year = calendar.component(.year, from: Date())
        let budgets = try await fetchBudgets(month: month, year: year)
        let goals = try await fetchSavingsGoals()

        let snapshot = DashboardSummaryUseCase(calendar: calendar).computeSnapshot(
            transactions: transactions,
            budgets: budgets,
            goals: goals,
            referenceDate: Date()
        )
        let widgetData = WidgetFinancialSnapshot(
            availableBalance: snapshot.totalAvailableBalance,
            monthlyExpenses: snapshot.monthlyExpenses,
            budgetUtilization: snapshot.overallBudgetUtilization,
            currencyCode: profile?.currencyCode ?? "INR"
        )
        WidgetSnapshotStore.save(widgetData, appGroup: configuration.appGroupIdentifier)
    }
}
