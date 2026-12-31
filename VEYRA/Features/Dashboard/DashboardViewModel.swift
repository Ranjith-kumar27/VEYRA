//
//  DashboardViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

@MainActor
@Observable
public final class DashboardViewModel {
    public var profile: UserProfile?
    public var snapshot: DashboardSnapshot?
    public var topInsight: AIInsight?
    public var isLoading = false
    public var errorMessage: String?

    private let financeRepository: FinanceRepositoryProtocol
    private let aiInsightsRepository: AIInsightsRepositoryProtocol
    private let summaryUseCase: DashboardSummaryUseCaseProtocol

    public init(
        financeRepository: FinanceRepositoryProtocol,
        aiInsightsRepository: AIInsightsRepositoryProtocol,
        summaryUseCase: DashboardSummaryUseCaseProtocol = DashboardSummaryUseCase()
    ) {
        self.financeRepository = financeRepository
        self.aiInsightsRepository = aiInsightsRepository
        self.summaryUseCase = summaryUseCase
    }

    public var currencyCode: String {
        profile?.currencyCode ?? "INR"
    }

    public var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let period: String
        switch hour {
        case 5..<12: period = "Good morning"
        case 12..<17: period = "Good afternoon"
        default: period = "Good evening"
        }
        let name = profile?.fullName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? period : "\(period), \(name)"
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let profileTask = financeRepository.fetchUserProfile()
            async let txTask = financeRepository.fetchTransactions(filter: nil)
            let now = Date()
            let cal = Calendar.current
            let month = cal.component(.month, from: now)
            let year = cal.component(.year, from: now)
            async let budgetsTask = financeRepository.fetchBudgets(month: month, year: year)
            async let goalsTask = financeRepository.fetchSavingsGoals()

            let (loadedProfile, transactions, budgets, goals) = try await (profileTask, txTask, budgetsTask, goalsTask)
            self.profile = loadedProfile
            self.snapshot = summaryUseCase.computeSnapshot(
                transactions: transactions,
                budgets: budgets,
                goals: goals,
                referenceDate: now
            )

            if let loadedProfile, loadedProfile.aiDataConsentGranted {
                let bundle = try? await aiInsightsRepository.generateInsights(
                    profile: loadedProfile,
                    transactions: transactions,
                    budgets: budgets,
                    goals: goals,
                    referenceDate: now
                )
                self.topInsight = bundle?.insights.first
            } else {
                self.topInsight = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
