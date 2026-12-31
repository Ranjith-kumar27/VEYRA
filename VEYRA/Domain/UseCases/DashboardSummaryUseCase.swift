//
//  DashboardSummaryUseCase.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct DashboardSnapshot: Equatable, Sendable {
    public let totalAvailableBalance: Decimal
    public let monthlyIncome: Decimal
    public let monthlyExpenses: Decimal
    public let totalSavings: Decimal
    public let previousMonthExpenses: Decimal
    public let expenseChangePercent: Double?
    public let overallBudgetUtilization: Double
    public let recentTransactions: [Transaction]
    public let categorySummary: [CategorySpendingTotal]
}

public protocol DashboardSummaryUseCaseProtocol: Sendable {
    func computeSnapshot(
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date
    ) -> DashboardSnapshot
}

public struct DashboardSummaryUseCase: DashboardSummaryUseCaseProtocol {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func computeSnapshot(
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date = Date()
    ) -> DashboardSnapshot {
        let totalIncomeAllTime = transactions
            .filter { $0.type == .income }
            .reduce(Decimal.zero) { $0 + $1.amount }
        let totalExpenseAllTime = transactions
            .filter { $0.type == .expense }
            .reduce(Decimal.zero) { $0 + $1.amount }
        let availableBalance = totalIncomeAllTime - totalExpenseAllTime

        let currentMonth = calendar.component(.month, from: referenceDate)
        let currentYear = calendar.component(.year, from: referenceDate)

        let currentMonthTransactions = transactions.filter {
            calendar.component(.month, from: $0.occurredAt) == currentMonth &&
            calendar.component(.year, from: $0.occurredAt) == currentYear
        }

        let monthlyIncome = currentMonthTransactions
            .filter { $0.type == .income }
            .reduce(Decimal.zero) { $0 + $1.amount }

        let monthlyExpenses = currentMonthTransactions
            .filter { $0.type == .expense }
            .reduce(Decimal.zero) { $0 + $1.amount }

        let prevDate = calendar.date(byAdding: .month, value: -1, to: referenceDate) ?? referenceDate
        let prevMonth = calendar.component(.month, from: prevDate)
        let prevYear = calendar.component(.year, from: prevDate)

        let previousMonthExpenses = transactions
            .filter {
                $0.type == .expense &&
                calendar.component(.month, from: $0.occurredAt) == prevMonth &&
                calendar.component(.year, from: $0.occurredAt) == prevYear
            }
            .reduce(Decimal.zero) { $0 + $1.amount }

        let expenseChangePercent: Double?
        if previousMonthExpenses > 0 {
            let diff = NSDecimalNumber(decimal: monthlyExpenses - previousMonthExpenses).doubleValue
            let prev = NSDecimalNumber(decimal: previousMonthExpenses).doubleValue
            expenseChangePercent = (diff / prev) * 100.0
        } else {
            expenseChangePercent = nil
        }

        let totalSavings = goals.reduce(Decimal.zero) { $0 + $1.currentAmount }

        // Overall budget utilization: prefer overall monthly budget if defined, otherwise sum of category limits
        let monthBudgets = budgets.filter { $0.month == currentMonth && $0.year == currentYear }
        let totalBudgetLimit: Decimal
        if let overallBudget = monthBudgets.first(where: { $0.category == nil }) {
            totalBudgetLimit = overallBudget.limitAmount
        } else {
            totalBudgetLimit = monthBudgets.reduce(Decimal.zero) { $0 + $1.limitAmount }
        }

        let utilization: Double
        if totalBudgetLimit > 0 {
            utilization = NSDecimalNumber(decimal: monthlyExpenses).doubleValue /
                NSDecimalNumber(decimal: totalBudgetLimit).doubleValue
        } else if monthlyIncome > 0 {
            utilization = NSDecimalNumber(decimal: monthlyExpenses).doubleValue /
                NSDecimalNumber(decimal: monthlyIncome).doubleValue
        } else {
            utilization = 0
        }

        // Category summary for current month expenses
        var grouped: [UUID: (TransactionCategory, Decimal)] = [:]
        for tx in currentMonthTransactions where tx.type == .expense {
            if let existing = grouped[tx.category.id] {
                grouped[tx.category.id] = (existing.0, existing.1 + tx.amount)
            } else {
                grouped[tx.category.id] = (tx.category, tx.amount)
            }
        }

        let totalExpenseDouble = max(NSDecimalNumber(decimal: monthlyExpenses).doubleValue, 0.0001)
        let categorySummary = grouped.values
            .map { category, amount in
                let pct = monthlyExpenses > 0
                    ? (NSDecimalNumber(decimal: amount).doubleValue / totalExpenseDouble) * 100.0
                    : 0
                return CategorySpendingTotal(category: category, amount: amount, percentage: pct)
            }
            .sorted { $0.amount > $1.amount }

        let recentTransactions = Array(
            transactions
                .sorted { $0.occurredAt > $1.occurredAt }
                .prefix(6)
        )

        return DashboardSnapshot(
            totalAvailableBalance: availableBalance,
            monthlyIncome: monthlyIncome,
            monthlyExpenses: monthlyExpenses,
            totalSavings: totalSavings,
            previousMonthExpenses: previousMonthExpenses,
            expenseChangePercent: expenseChangePercent,
            overallBudgetUtilization: max(0, utilization),
            recentTransactions: recentTransactions,
            categorySummary: categorySummary
        )
    }
}
