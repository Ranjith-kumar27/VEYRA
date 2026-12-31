//
//  SwiftDataRepositoryTests.swift
//  VEYRATests
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftData
import XCTest
@testable import VEYRA

final class SwiftDataRepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var keychain: InMemoryKeychainStore!
    private var financeRepo: SwiftDataFinanceRepository!
    private var authRepo: AuthRepository!
    private var aiRepo: AIInsightsRepository!

    override func setUp() async throws {
        container = try VeyraModelContainerFactory.makeContainer(inMemory: true)
        keychain = InMemoryKeychainStore()
        let config = AppConfiguration(
            environment: .development,
            apiBaseURL: URL(string: "https://api-dev.veyra.example.com"),
            publicAnonKey: "REPLACE_WITH_DEV_PUBLIC_ANON_KEY",
            appGroupIdentifier: "group.com.ranjithkumar.veyra.shared"
        )
        let network = StubNetworkClient()
        financeRepo = SwiftDataFinanceRepository(modelContainer: container, networkClient: network, configuration: config)
        authRepo = AuthRepository(keychain: keychain, networkClient: network, configuration: config, financeRepository: financeRepo)
        aiRepo = AIInsightsRepository(modelContainer: container, networkClient: network, configuration: config)
    }

    func testTransactionCRUDAndFiltering() async throws {
        try await financeRepo.seedDefaultCategoriesIfNeeded()
        let categories = try await financeRepo.fetchCategories()
        let groceries = try XCTUnwrap(categories.first { $0.name == "Groceries" })
        let salary = try XCTUnwrap(categories.first { $0.name == "Salary" })

        let tx1 = Transaction(title: "Weekly Market", amount: 2400, type: .expense, category: groceries, paymentMethod: .upi)
        let tx2 = Transaction(title: "Monthly Salary", amount: 90000, type: .income, category: salary, paymentMethod: .bankTransfer)
        try await financeRepo.saveTransaction(tx1)
        try await financeRepo.saveTransaction(tx2)

        let all = try await financeRepo.fetchTransactions(filter: nil)
        XCTAssertEqual(all.count, 2)

        let onlyExpenses = try await financeRepo.fetchTransactions(filter: TransactionFilter(type: .expense))
        XCTAssertEqual(onlyExpenses.count, 1)
        XCTAssertEqual(onlyExpenses.first?.title, "Weekly Market")

        let searchMatch = try await financeRepo.fetchTransactions(filter: TransactionFilter(searchText: "Market"))
        XCTAssertEqual(searchMatch.count, 1)

        try await financeRepo.deleteTransaction(id: tx1.id)
        let remaining = try await financeRepo.fetchTransactions(filter: nil)
        XCTAssertEqual(remaining.count, 1)
        XCTAssertEqual(remaining.first?.id, tx2.id)
    }

    func testInvalidTransactionThrowsValidationError() async throws {
        let cat = TransactionCategory(name: "Test", symbolName: "tag", hexColor: "#01D175", kind: .expense)
        let invalid = Transaction(title: "  ", amount: 100, type: .expense, category: cat)
        do {
            try await financeRepo.saveTransaction(invalid)
            XCTFail("Expected invalidTitle error")
        } catch let error as FinanceRepositoryError {
            XCTAssertEqual(error, .invalidTitle)
        }
    }

    func testSavingsGoalContributionsAccumulate() async throws {
        let goal = SavingsGoal(title: "Emergency Fund", targetAmount: 100000, targetDate: Date().addingTimeInterval(86400 * 90))
        try await financeRepo.saveSavingsGoal(goal)

        let updated = try await financeRepo.addContribution(GoalContribution(amount: 25000, note: "Bonus"), toGoalID: goal.id)
        XCTAssertEqual(updated.currentAmount, 25000)
        XCTAssertEqual(updated.contributions.count, 1)
        XCTAssertEqual(updated.progressRatio, 0.25, accuracy: 0.001)
    }

    func testAuthSignUpSignInLogoutAndDeleteAccount() async throws {
        let session = try await authRepo.signUp(email: "ranjith@veyra.app", password: "Password123", fullName: "Ranjithkumar")
        XCTAssertEqual(session.email, "ranjith@veyra.app")

        let active = await authRepo.currentSession()
        XCTAssertNotNil(active)

        try await authRepo.logout()
        let afterLogout = await authRepo.currentSession()
        XCTAssertNil(afterLogout)

        let signedIn = try await authRepo.signIn(email: "ranjith@veyra.app", password: "Password123")
        XCTAssertEqual(signedIn.userID, session.userID)

        try await authRepo.deleteAccount()
        let profileAfterDelete = try await financeRepo.fetchUserProfile()
        XCTAssertNil(profileAfterDelete)
    }

    func testAIInsightsRequiresExplicitConsent() async throws {
        let profile = UserProfile(email: "r@veyra.app", fullName: "Ranjithkumar", aiDataConsentGranted: false)
        do {
            _ = try await aiRepo.generateInsights(profile: profile, transactions: [], budgets: [], goals: [], referenceDate: Date())
            XCTFail("Expected consentRequired error")
        } catch let error as AIInsightsError {
            XCTAssertEqual(error, .consentRequired)
        }
    }
}
