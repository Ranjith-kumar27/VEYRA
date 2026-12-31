//
//  ViewModelTests.swift
//  VEYRATests
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftData
import XCTest
@testable import VEYRA

@MainActor
final class ViewModelTests: XCTestCase {
    private var container: ModelContainer!
    private var financeRepo: SwiftDataFinanceRepository!
    private var authRepo: AuthRepository!
    private var aiRepo: AIInsightsRepository!
    private var notificationSpy: SpyNotificationService!

    override func setUp() async throws {
        container = try VeyraModelContainerFactory.makeContainer(inMemory: true)
        let keychain = InMemoryKeychainStore()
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
        notificationSpy = SpyNotificationService()
    }

    func testDashboardViewModelLoadsSnapshot() async throws {
        let profile = UserProfile(email: "r@veyra.app", fullName: "Ranjithkumar", currencyCode: "INR", aiDataConsentGranted: true)
        try await financeRepo.saveUserProfile(profile)
        try await PreviewDataSeeder.seedDemoPortfolio(into: financeRepo, profile: profile)

        let vm = DashboardViewModel(financeRepository: financeRepo, aiInsightsRepository: aiRepo)
        await vm.load()

        XCTAssertNotNil(vm.snapshot)
        XCTAssertEqual(vm.currencyCode, "INR")
        XCTAssertFalse(vm.snapshot?.recentTransactions.isEmpty ?? true)
        XCTAssertNotNil(vm.topInsight)
    }

    func testSavingsGoalsViewModelTriggersCompletionNotification() async throws {
        let vm = SavingsGoalsViewModel(financeRepository: financeRepo, notificationService: notificationSpy)
        try await vm.createGoal(
            title: "Laptop Upgrade",
            targetAmount: 50000,
            targetDate: Date().addingTimeInterval(86400 * 30),
            symbolName: "laptopcomputer",
            notes: ""
        )

        let goal = try XCTUnwrap(vm.goals.first)
        try await vm.contribute(amount: 50000, note: "Full save", to: goal)

        XCTAssertEqual(notificationSpy.completedGoalAlerts, ["Laptop Upgrade"])
    }

    func testAuthenticationViewModelHandlesInvalidCredentialsGracefully() async {
        let vm = AuthenticationViewModel(authRepository: authRepo)
        vm.mode = .signIn
        vm.email = "unknown@veyra.app"
        vm.password = "WrongPass1"

        var authenticated = false
        await vm.submit { _ in authenticated = true }

        XCTAssertFalse(authenticated)
        XCTAssertNotNil(vm.errorMessage)
    }
}
