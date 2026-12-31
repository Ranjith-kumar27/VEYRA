//
//  Budget.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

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

    public var remainingAmount: Decimal {
        budget.limitAmount - spentAmount
    }

    public var utilizationRatio: Double {
        guard budget.limitAmount > 0 else { return 0 }
        let ratio = NSDecimalNumber(decimal: spentAmount).doubleValue /
            NSDecimalNumber(decimal: budget.limitAmount).doubleValue
        return max(0, ratio)
    }

    public var healthState: BudgetHealthState {
        if utilizationRatio >= 1.0 {
            return .exceeded
        } else if utilizationRatio >= budget.alertThresholdPercent {
            return .approachingLimit
        }
        return .onTrack
    }
}
