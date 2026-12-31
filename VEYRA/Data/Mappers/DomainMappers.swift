//
//  DomainMappers.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum DomainMappers {
    public static func toDomain(_ record: UserProfileRecord) -> UserProfile {
        UserProfile(
            id: record.id,
            email: record.email,
            fullName: record.fullName,
            currencyCode: record.currencyCode,
            countryCode: record.countryCode,
            monthlyIncomeTarget: record.monthlyIncomeTarget,
            savingsTargetPercentage: record.savingsTargetPercentage,
            appearancePreference: AppearancePreference(rawValue: record.appearancePreferenceRaw) ?? .system,
            biometricLockEnabled: record.biometricLockEnabled,
            aiDataConsentGranted: record.aiDataConsentGranted,
            notificationPreferences: NotificationPreferences(
                budgetThresholdsEnabled: record.budgetThresholdsEnabled,
                overspendingAlertsEnabled: record.overspendingAlertsEnabled,
                goalRemindersEnabled: record.goalRemindersEnabled,
                monthlySummaryEnabled: record.monthlySummaryEnabled
            ),
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
    }

    public static func toDomain(_ record: TransactionCategoryRecord) -> TransactionCategory {
        TransactionCategory(
            id: record.id,
            name: record.name,
            symbolName: record.symbolName,
            hexColor: record.hexColor,
            kind: TransactionType(rawValue: record.kindRaw) ?? .expense,
            isCustom: record.isCustom,
            sortOrder: record.sortOrder
        )
    }

    public static func toDomain(_ record: TransactionRecord) -> Transaction {
        let fallbackCategory = TransactionCategory(
            name: "General",
            symbolName: "tag.fill",
            hexColor: "#64748B",
            kind: TransactionType(rawValue: record.typeRaw) ?? .expense
        )
        let category = record.category.map(toDomain) ?? fallbackCategory
        return Transaction(
            id: record.id,
            title: record.title,
            amount: record.amount,
            type: TransactionType(rawValue: record.typeRaw) ?? .expense,
            category: category,
            occurredAt: record.occurredAt,
            paymentMethod: PaymentMethod(rawValue: record.paymentMethodRaw) ?? .card,
            notes: record.notes,
            syncStatus: SyncStatus(rawValue: record.syncStatusRaw) ?? .pendingUpload,
            syncVersion: record.syncVersion,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
    }

    public static func toDomain(_ record: BudgetRecord) -> Budget {
        Budget(
            id: record.id,
            name: record.name,
            limitAmount: record.limitAmount,
            month: record.month,
            year: record.year,
            alertThresholdPercent: record.alertThresholdPercent,
            category: record.category.map(toDomain),
            syncStatus: SyncStatus(rawValue: record.syncStatusRaw) ?? .pendingUpload,
            updatedAt: record.updatedAt
        )
    }

    public static func toDomain(_ record: SavingsGoalRecord) -> SavingsGoal {
        let mappedContributions = record.contributions
            .map { GoalContribution(id: $0.id, amount: $0.amount, contributedAt: $0.contributedAt, note: $0.note) }
            .sorted { $0.contributedAt > $1.contributedAt }
        return SavingsGoal(
            id: record.id,
            title: record.title,
            targetAmount: record.targetAmount,
            currentAmount: record.currentAmount,
            targetDate: record.targetDate,
            symbolName: record.symbolName,
            notes: record.notes,
            contributions: mappedContributions,
            syncStatus: SyncStatus(rawValue: record.syncStatusRaw) ?? .pendingUpload,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt
        )
    }

    public static func toDomain(_ record: AIInsightRecord) -> AIInsight {
        AIInsight(
            id: record.id,
            title: record.title,
            summary: record.summary,
            recommendation: record.recommendation,
            severity: InsightSeverity(rawValue: record.severityRaw) ?? .advisory,
            categoryTag: record.categoryTag,
            generatedAt: record.generatedAt,
            monthKey: record.monthKey,
            isDismissed: record.isDismissed
        )
    }
}
