//
//  PreviewDataSeeder.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum PreviewDataSeeder {
    public static func seedDemoPortfolio(
        into repository: FinanceRepositoryProtocol,
        profile: UserProfile
    ) async throws {
        try await repository.seedDefaultCategoriesIfNeeded()
        let categories = try await repository.fetchCategories()
        func cat(_ name: String, fallbackKind: TransactionType) -> TransactionCategory {
            categories.first(where: { $0.name == name })
                ?? TransactionCategory(name: name, symbolName: "tag.fill", hexColor: "#01D175", kind: fallbackKind)
        }

        let calendar = Calendar.current
        let now = Date()
        let month = calendar.component(.month, from: now)
        let year = calendar.component(.year, from: now)

        func daysAgo(_ d: Int) -> Date {
            calendar.date(byAdding: .day, value: -d, to: now) ?? now
        }

        let baseIncome = profile.monthlyIncomeTarget > 0 ? profile.monthlyIncomeTarget : Decimal(120000)
        let samples: [Transaction] = [
            Transaction(title: "Monthly Salary", amount: baseIncome, type: .income, category: cat("Salary", fallbackKind: .income), occurredAt: daysAgo(12), paymentMethod: .bankTransfer, notes: "Primary payroll deposit"),
            Transaction(title: "Advisory Consulting", amount: 18500, type: .income, category: cat("Freelance", fallbackKind: .income), occurredAt: daysAgo(7), paymentMethod: .bankTransfer, notes: "Product architecture review"),
            Transaction(title: "Apartment Rent", amount: 28000, type: .expense, category: cat("Housing & Rent", fallbackKind: .expense), occurredAt: daysAgo(10), paymentMethod: .bankTransfer),
            Transaction(title: "Fresh Market Groceries", amount: 6450, type: .expense, category: cat("Groceries", fallbackKind: .expense), occurredAt: daysAgo(5), paymentMethod: .upi),
            Transaction(title: "Artisan Coffee & Lunch", amount: 1850, type: .expense, category: cat("Dining & Coffee", fallbackKind: .expense), occurredAt: daysAgo(3), paymentMethod: .card),
            Transaction(title: "Metro & Fuel", amount: 3200, type: .expense, category: cat("Transport", fallbackKind: .expense), occurredAt: daysAgo(4), paymentMethod: .card),
            Transaction(title: "Fiber Internet & Power", amount: 2950, type: .expense, category: cat("Utilities", fallbackKind: .expense), occurredAt: daysAgo(6), paymentMethod: .upi),
            Transaction(title: "Cloud & Media Plans", amount: 1499, type: .expense, category: cat("Subscriptions", fallbackKind: .expense), occurredAt: daysAgo(2), paymentMethod: .card)
        ]

        for tx in samples {
            try await repository.saveTransaction(tx)
        }

        let budgets: [Budget] = [
            Budget(name: "Overall Monthly Budget", limitAmount: 65000, month: month, year: year, alertThresholdPercent: 0.80, category: nil),
            Budget(name: "Groceries", limitAmount: 10000, month: month, year: year, alertThresholdPercent: 0.80, category: cat("Groceries", fallbackKind: .expense)),
            Budget(name: "Dining & Coffee", limitAmount: 4500, month: month, year: year, alertThresholdPercent: 0.80, category: cat("Dining & Coffee", fallbackKind: .expense))
        ]
        for b in budgets {
            try await repository.saveBudget(b)
        }

        let targetDate = calendar.date(byAdding: .month, value: 8, to: now) ?? now
        let emergencyGoal = SavingsGoal(
            title: "Emergency Reserve",
            targetAmount: 300000,
            currentAmount: 145000,
            targetDate: targetDate,
            symbolName: "shield.checkered",
            notes: "6 months of essential living expenses"
        )
        try await repository.saveSavingsGoal(emergencyGoal)
    }
}
