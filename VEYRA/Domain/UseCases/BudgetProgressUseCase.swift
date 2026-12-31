//
//  BudgetProgressUseCase.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct BudgetProgressUseCase: Sendable {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func evaluate(budgets: [Budget], transactions: [Transaction]) -> [BudgetProgress] {
        budgets.map { budget in
            let matchingExpenses = transactions.filter { tx in
                guard tx.type == .expense else { return false }
                let txMonth = calendar.component(.month, from: tx.occurredAt)
                let txYear = calendar.component(.year, from: tx.occurredAt)
                guard txMonth == budget.month && txYear == budget.year else { return false }
                if let category = budget.category {
                    return tx.category.id == category.id
                }
                return true
            }
            let spent = matchingExpenses.reduce(Decimal.zero) { $0 + $1.amount }
            return BudgetProgress(budget: budget, spentAmount: spent)
        }
        .sorted { $0.utilizationRatio > $1.utilizationRatio }
    }
}
