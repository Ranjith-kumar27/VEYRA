//
//  FinanceUseCasesTests.swift
//  VEYRATests
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import XCTest
@testable import VEYRA

final class FinanceUseCasesTests: XCTestCase {
    private let salaryCategory = TransactionCategory(name: "Salary", symbolName: "briefcase.fill", hexColor: "#01D175", kind: .income)
    private let foodCategory = TransactionCategory(name: "Dining & Coffee", symbolName: "fork.knife", hexColor: "#F59E0B", kind: .expense)
    private let groceryCategory = TransactionCategory(name: "Groceries", symbolName: "cart.fill", hexColor: "#10B981", kind: .expense)

    func testDashboardSummaryComputesBalancesAndUtilizationCorrectly() {
        let now = Date()
        let transactions = [
            Transaction(title: "Payroll", amount: 100000, type: .income, category: salaryCategory, occurredAt: now),
            Transaction(title: "Groceries", amount: 8000, type: .expense, category: groceryCategory, occurredAt: now),
            Transaction(title: "Coffee", amount: 2000, type: .expense, category: foodCategory, occurredAt: now)
        ]

        let cal = Calendar.current
        let month = cal.component(.month, from: now)
        let year = cal.component(.year, from: now)
        let budgets = [Budget(name: "Monthly Cap", limitAmount: 50000, month: month, year: year)]
        let goals = [SavingsGoal(title: "Emergency", targetAmount: 200000, currentAmount: 75000, targetDate: now)]

        let snapshot = DashboardSummaryUseCase(calendar: cal).computeSnapshot(
            transactions: transactions,
            budgets: budgets,
            goals: goals,
            referenceDate: now
        )

        XCTAssertEqual(snapshot.totalAvailableBalance, 90000)
        XCTAssertEqual(snapshot.monthlyIncome, 100000)
        XCTAssertEqual(snapshot.monthlyExpenses, 10000)
        XCTAssertEqual(snapshot.totalSavings, 75000)
        XCTAssertEqual(snapshot.overallBudgetUtilization, 0.20, accuracy: 0.001)
        XCTAssertEqual(snapshot.categorySummary.first?.category.name, "Groceries")
    }

    func testBudgetProgressDetectsApproachingAndExceededStates() {
        let now = Date()
        let cal = Calendar.current
        let month = cal.component(.month, from: now)
        let year = cal.component(.year, from: now)

        let txs = [
            Transaction(title: "Dinner", amount: 4500, type: .expense, category: foodCategory, occurredAt: now),
            Transaction(title: "Supermarket", amount: 8500, type: .expense, category: groceryCategory, occurredAt: now)
        ]
        let foodBudget = Budget(name: "Dining", limitAmount: 4000, month: month, year: year, alertThresholdPercent: 0.80, category: foodCategory)
        let groceryBudget = Budget(name: "Groceries", limitAmount: 10000, month: month, year: year, alertThresholdPercent: 0.80, category: groceryCategory)

        let results = BudgetProgressUseCase(calendar: cal).evaluate(budgets: [foodBudget, groceryBudget], transactions: txs)
        XCTAssertEqual(results.count, 2)
        XCTAssertEqual(results.first(where: { $0.budget.id == foodBudget.id })?.healthState, .exceeded)
        XCTAssertEqual(results.first(where: { $0.budget.id == groceryBudget.id })?.healthState, .approachingLimit)
    }

    func testAnalyticsReportAndCSVGeneration() {
        let now = Date()
        let txs = [
            Transaction(title: "Salary", amount: 50000, type: .income, category: salaryCategory, occurredAt: now),
            Transaction(title: "Groceries", amount: 5000, type: .expense, category: groceryCategory, occurredAt: now)
        ]
        let useCase = AnalyticsAndReportUseCase()
        let report = useCase.buildReport(transactions: txs, timeframe: .monthly, referenceDate: now)

        XCTAssertEqual(report.totalIncome, 50000)
        XCTAssertEqual(report.totalExpenses, 5000)
        XCTAssertEqual(report.netSavings, 45000)
        XCTAssertEqual(report.savingsRate, 90.0, accuracy: 0.01)

        let csv = useCase.generateCSV(transactions: txs, currencyCode: "INR")
        XCTAssertTrue(csv.contains("Date,Title,Category,Type,Amount,Currency,Payment Method,Notes"))
        XCTAssertTrue(csv.contains("\"Salary\""))
        XCTAssertTrue(csv.contains("\"Groceries\""))
    }

    func testLocalFinancialInsightEngineDetectsOverrunWithoutFabrication() {
        let now = Date()
        let cal = Calendar.current
        let month = cal.component(.month, from: now)
        let year = cal.component(.year, from: now)
        let profile = UserProfile(email: "r@example.com", fullName: "Ranjithkumar", currencyCode: "INR", aiDataConsentGranted: true)
        let txs = [
            Transaction(title: "Salary", amount: 60000, type: .income, category: salaryCategory, occurredAt: now),
            Transaction(title: "Cafe", amount: 6000, type: .expense, category: foodCategory, occurredAt: now)
        ]
        let budgets = [Budget(name: "Dining", limitAmount: 4000, month: month, year: year, category: foodCategory)]

        let bundle = LocalFinancialInsightEngine(calendar: cal).analyze(
            profile: profile,
            transactions: txs,
            budgets: budgets,
            goals: [],
            referenceDate: now
        )

        XCTAssertFalse(bundle.insights.isEmpty)
        XCTAssertTrue(bundle.insights.contains(where: { $0.title.contains("Dining Budget Exceeded") }))
    }

    func testInputValidators() {
        XCTAssertTrue(InputValidator.isValidEmail("ranjith@veyra.app"))
        XCTAssertFalse(InputValidator.isValidEmail("invalid-email"))
        XCTAssertTrue(InputValidator.isStrongPassword("Veyra2026"))
        XCTAssertFalse(InputValidator.isStrongPassword("short1"))
        XCTAssertEqual(InputValidator.parsePositiveAmount("1,250.50"), Decimal(string: "1250.50"))
        XCTAssertNil(InputValidator.parsePositiveAmount("-50"))
        XCTAssertNil(InputValidator.parsePositiveAmount("0"))
    }
}
