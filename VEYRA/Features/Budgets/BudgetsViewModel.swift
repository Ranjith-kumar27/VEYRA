//
//  BudgetsViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct BudgetMonthComparison: Equatable {
    public let currentMonthTotalLimit: Decimal
    public let currentMonthTotalSpent: Decimal
    public let previousMonthTotalSpent: Decimal
}

@MainActor
@Observable
public final class BudgetsViewModel {
    public var selectedDate: Date = Date()
    public var budgetProgressList: [BudgetProgress] = []
    public var previousMonthProgressList: [BudgetProgress] = []
    public var expenseCategories: [TransactionCategory] = []
    public var currencyCode: String = "INR"
    public var isLoading = false
    public var errorMessage: String?

    private let financeRepository: FinanceRepositoryProtocol
    private let progressUseCase = BudgetProgressUseCase()

    public init(financeRepository: FinanceRepositoryProtocol) {
        self.financeRepository = financeRepository
    }

    public var currentMonth: Int {
        Calendar.current.component(.month, from: selectedDate)
    }

    public var currentYear: Int {
        Calendar.current.component(.year, from: selectedDate)
    }

    public var overspentBudgets: [BudgetProgress] {
        budgetProgressList.filter { $0.healthState == .exceeded }
    }

    public var comparison: BudgetMonthComparison {
        let limit = budgetProgressList.reduce(Decimal.zero) { $0 + $1.budget.limitAmount }
        let spent = budgetProgressList.reduce(Decimal.zero) { $0 + $1.spentAmount }
        let prevSpent = previousMonthProgressList.reduce(Decimal.zero) { $0 + $1.spentAmount }
        return BudgetMonthComparison(
            currentMonthTotalLimit: limit,
            currentMonthTotalSpent: spent,
            previousMonthTotalSpent: prevSpent
        )
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let cal = Calendar.current
            let prevDate = cal.date(byAdding: .month, value: -1, to: selectedDate) ?? selectedDate
            let prevMonth = cal.component(.month, from: prevDate)
            let prevYear = cal.component(.year, from: prevDate)

            async let profileTask = financeRepository.fetchUserProfile()
            async let categoriesTask = financeRepository.fetchCategories()
            async let txsTask = financeRepository.fetchTransactions(filter: nil)
            async let budgetsTask = financeRepository.fetchBudgets(month: currentMonth, year: currentYear)
            async let prevBudgetsTask = financeRepository.fetchBudgets(month: prevMonth, year: prevYear)

            let (profile, categories, txs, budgets, prevBudgets) = try await (
                profileTask, categoriesTask, txsTask, budgetsTask, prevBudgetsTask
            )
            self.currencyCode = profile?.currencyCode ?? "INR"
            self.expenseCategories = categories.filter { $0.kind == .expense }
            self.budgetProgressList = progressUseCase.evaluate(budgets: budgets, transactions: txs)
            self.previousMonthProgressList = progressUseCase.evaluate(budgets: prevBudgets, transactions: txs)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func shiftMonth(by delta: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: delta, to: selectedDate) {
            selectedDate = updated
            Task { await load() }
        }
    }

    public func saveBudget(
        id: UUID? = nil,
        name: String,
        limit: Decimal,
        threshold: Double,
        category: TransactionCategory?
    ) async throws {
        let budget = Budget(
            id: id ?? UUID(),
            name: name,
            limitAmount: limit,
            month: currentMonth,
            year: currentYear,
            alertThresholdPercent: threshold,
            category: category
        )
        try await financeRepository.saveBudget(budget)
        await load()
    }

    public func deleteBudget(id: UUID) async {
        do {
            try await financeRepository.deleteBudget(id: id)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
