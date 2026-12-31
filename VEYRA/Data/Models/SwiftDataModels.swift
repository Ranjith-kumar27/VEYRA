//
//  SwiftDataModels.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import SwiftData

public enum VEYRASchemaV1: VersionedSchema {
    public static var versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            UserProfileRecord.self,
            TransactionCategoryRecord.self,
            TransactionRecord.self,
            BudgetRecord.self,
            SavingsGoalRecord.self,
            GoalContributionRecord.self,
            AIInsightRecord.self
        ]
    }

    @Model
    public final class UserProfileRecord {
        @Attribute(.unique) public var id: UUID
        public var email: String
        public var fullName: String
        public var currencyCode: String
        public var countryCode: String
        public var monthlyIncomeTarget: Decimal
        public var savingsTargetPercentage: Double
        public var appearancePreferenceRaw: String
        public var biometricLockEnabled: Bool
        public var aiDataConsentGranted: Bool
        public var budgetThresholdsEnabled: Bool
        public var overspendingAlertsEnabled: Bool
        public var goalRemindersEnabled: Bool
        public var monthlySummaryEnabled: Bool
        public var createdAt: Date
        public var updatedAt: Date

        public init(
            id: UUID,
            email: String,
            fullName: String,
            currencyCode: String,
            countryCode: String,
            monthlyIncomeTarget: Decimal,
            savingsTargetPercentage: Double,
            appearancePreferenceRaw: String,
            biometricLockEnabled: Bool,
            aiDataConsentGranted: Bool,
            budgetThresholdsEnabled: Bool,
            overspendingAlertsEnabled: Bool,
            goalRemindersEnabled: Bool,
            monthlySummaryEnabled: Bool,
            createdAt: Date,
            updatedAt: Date
        ) {
            self.id = id
            self.email = email
            self.fullName = fullName
            self.currencyCode = currencyCode
            self.countryCode = countryCode
            self.monthlyIncomeTarget = monthlyIncomeTarget
            self.savingsTargetPercentage = savingsTargetPercentage
            self.appearancePreferenceRaw = appearancePreferenceRaw
            self.biometricLockEnabled = biometricLockEnabled
            self.aiDataConsentGranted = aiDataConsentGranted
            self.budgetThresholdsEnabled = budgetThresholdsEnabled
            self.overspendingAlertsEnabled = overspendingAlertsEnabled
            self.goalRemindersEnabled = goalRemindersEnabled
            self.monthlySummaryEnabled = monthlySummaryEnabled
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class TransactionCategoryRecord {
        @Attribute(.unique) public var id: UUID
        public var name: String
        public var symbolName: String
        public var hexColor: String
        public var kindRaw: String
        public var isCustom: Bool
        public var sortOrder: Int
        public var isDeleted: Bool
        public var updatedAt: Date

        public init(
            id: UUID,
            name: String,
            symbolName: String,
            hexColor: String,
            kindRaw: String,
            isCustom: Bool,
            sortOrder: Int,
            isDeleted: Bool = false,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.name = name
            self.symbolName = symbolName
            self.hexColor = hexColor
            self.kindRaw = kindRaw
            self.isCustom = isCustom
            self.sortOrder = sortOrder
            self.isDeleted = isDeleted
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class TransactionRecord {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var amount: Decimal
        public var typeRaw: String
        public var category: TransactionCategoryRecord?
        public var occurredAt: Date
        public var paymentMethodRaw: String
        public var notes: String
        public var syncStatusRaw: String
        public var syncVersion: Int
        public var isDeleted: Bool
        public var createdAt: Date
        public var updatedAt: Date

        public init(
            id: UUID,
            title: String,
            amount: Decimal,
            typeRaw: String,
            category: TransactionCategoryRecord?,
            occurredAt: Date,
            paymentMethodRaw: String,
            notes: String,
            syncStatusRaw: String,
            syncVersion: Int,
            isDeleted: Bool = false,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.amount = amount
            self.typeRaw = typeRaw
            self.category = category
            self.occurredAt = occurredAt
            self.paymentMethodRaw = paymentMethodRaw
            self.notes = notes
            self.syncStatusRaw = syncStatusRaw
            self.syncVersion = syncVersion
            self.isDeleted = isDeleted
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class BudgetRecord {
        @Attribute(.unique) public var id: UUID
        public var name: String
        public var limitAmount: Decimal
        public var month: Int
        public var year: Int
        public var alertThresholdPercent: Double
        public var category: TransactionCategoryRecord?
        public var syncStatusRaw: String
        public var isDeleted: Bool
        public var updatedAt: Date

        public init(
            id: UUID,
            name: String,
            limitAmount: Decimal,
            month: Int,
            year: Int,
            alertThresholdPercent: Double,
            category: TransactionCategoryRecord?,
            syncStatusRaw: String,
            isDeleted: Bool = false,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.name = name
            self.limitAmount = limitAmount
            self.month = month
            self.year = year
            self.alertThresholdPercent = alertThresholdPercent
            self.category = category
            self.syncStatusRaw = syncStatusRaw
            self.isDeleted = isDeleted
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class SavingsGoalRecord {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var targetAmount: Decimal
        public var currentAmount: Decimal
        public var targetDate: Date
        public var symbolName: String
        public var notes: String
        @Relationship(deleteRule: .cascade, inverse: \GoalContributionRecord.goal)
        public var contributions: [GoalContributionRecord]
        public var syncStatusRaw: String
        public var isDeleted: Bool
        public var createdAt: Date
        public var updatedAt: Date

        public init(
            id: UUID,
            title: String,
            targetAmount: Decimal,
            currentAmount: Decimal,
            targetDate: Date,
            symbolName: String,
            notes: String,
            contributions: [GoalContributionRecord] = [],
            syncStatusRaw: String,
            isDeleted: Bool = false,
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
            self.syncStatusRaw = syncStatusRaw
            self.isDeleted = isDeleted
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class GoalContributionRecord {
        @Attribute(.unique) public var id: UUID
        public var amount: Decimal
        public var contributedAt: Date
        public var note: String
        public var goal: SavingsGoalRecord?

        public init(
            id: UUID,
            amount: Decimal,
            contributedAt: Date,
            note: String,
            goal: SavingsGoalRecord? = nil
        ) {
            self.id = id
            self.amount = amount
            self.contributedAt = contributedAt
            self.note = note
            self.goal = goal
        }
    }

    @Model
    public final class AIInsightRecord {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var summary: String
        public var recommendation: String
        public var severityRaw: String
        public var categoryTag: String
        public var generatedAt: Date
        public var monthKey: String
        public var isDismissed: Bool

        public init(
            id: UUID,
            title: String,
            summary: String,
            recommendation: String,
            severityRaw: String,
            categoryTag: String,
            generatedAt: Date,
            monthKey: String,
            isDismissed: Bool
        ) {
            self.id = id
            self.title = title
            self.summary = summary
            self.recommendation = recommendation
            self.severityRaw = severityRaw
            self.categoryTag = categoryTag
            self.generatedAt = generatedAt
            self.monthKey = monthKey
            self.isDismissed = isDismissed
        }
    }
}

public enum VEYRAMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [VEYRASchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}

public typealias UserProfileRecord = VEYRASchemaV1.UserProfileRecord
public typealias TransactionCategoryRecord = VEYRASchemaV1.TransactionCategoryRecord
public typealias TransactionRecord = VEYRASchemaV1.TransactionRecord
public typealias BudgetRecord = VEYRASchemaV1.BudgetRecord
public typealias SavingsGoalRecord = VEYRASchemaV1.SavingsGoalRecord
public typealias GoalContributionRecord = VEYRASchemaV1.GoalContributionRecord
public typealias AIInsightRecord = VEYRASchemaV1.AIInsightRecord
