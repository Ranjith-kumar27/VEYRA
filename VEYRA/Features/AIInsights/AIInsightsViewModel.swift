//
//  AIInsightsViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

@MainActor
@Observable
public final class AIInsightsViewModel {
    public var profile: UserProfile?
    public var bundle: AIInsightsBundle?
    public var isLoading = false
    public var errorMessage: String?

    private let financeRepository: FinanceRepositoryProtocol
    private let aiInsightsRepository: AIInsightsRepositoryProtocol

    public init(
        financeRepository: FinanceRepositoryProtocol,
        aiInsightsRepository: AIInsightsRepositoryProtocol
    ) {
        self.financeRepository = financeRepository
        self.aiInsightsRepository = aiInsightsRepository
    }

    public var hasConsent: Bool {
        profile?.aiDataConsentGranted ?? false
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            guard let loadedProfile = try await financeRepository.fetchUserProfile() else {
                return
            }
            self.profile = loadedProfile

            guard loadedProfile.aiDataConsentGranted else {
                self.bundle = nil
                return
            }

            let now = Date()
            let cal = Calendar.current
            let month = cal.component(.month, from: now)
            let year = cal.component(.year, from: now)

            async let txTask = financeRepository.fetchTransactions(filter: nil)
            async let budgetsTask = financeRepository.fetchBudgets(month: month, year: year)
            async let goalsTask = financeRepository.fetchSavingsGoals()

            let (txs, budgets, goals) = try await (txTask, budgetsTask, goalsTask)
            self.bundle = try await aiInsightsRepository.generateInsights(
                profile: loadedProfile,
                transactions: txs,
                budgets: budgets,
                goals: goals,
                referenceDate: now
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func grantConsentAndAnalyze() async {
        guard var currentProfile = profile else { return }
        currentProfile.aiDataConsentGranted = true
        try? await financeRepository.saveUserProfile(currentProfile)
        await load()
    }

    public func dismissInsight(id: UUID) async {
        try? await aiInsightsRepository.dismissInsight(id: id)
        if let current = bundle {
            let remaining = current.insights.filter { $0.id != id }
            bundle = AIInsightsBundle(
                monthlySummary: current.monthlySummary,
                insights: remaining,
                sourceDescription: current.sourceDescription,
                generatedAt: current.generatedAt
            )
        }
    }
}
