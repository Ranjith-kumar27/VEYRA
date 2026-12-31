//
//  SavingsGoal.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct GoalContribution: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var amount: Decimal
    public var contributedAt: Date
    public var note: String

    public init(
        id: UUID = UUID(),
        amount: Decimal,
        contributedAt: Date = Date(),
        note: String = ""
    ) {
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

    public var remainingAmount: Decimal {
        max(0, targetAmount - currentAmount)
    }

    public var isCompleted: Bool {
        targetAmount > 0 && currentAmount >= targetAmount
    }
}
