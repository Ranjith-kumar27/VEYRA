//
//  AIInsightsRepository.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import SwiftData

public enum AIInsightsError: Error, LocalizedError, Equatable {
    case consentRequired

    public var errorDescription: String? {
        switch self {
        case .consentRequired:
            return "Enable AI Financial Insights consent in Privacy Settings to analyze your ledger."
        }
    }
}

@ModelActor
public actor AIInsightsRepository: AIInsightsRepositoryProtocol {
    private let networkClient: NetworkClientProtocol
    private let configuration: AppConfiguration
    private let engine = LocalFinancialInsightEngine()

    public init(
        modelContainer: ModelContainer,
        networkClient: NetworkClientProtocol,
        configuration: AppConfiguration
    ) {
        self.modelContainer = modelContainer
        let context = ModelContext(modelContainer)
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: context)
        self.networkClient = networkClient
        self.configuration = configuration
    }

    public func generateInsights(
        profile: UserProfile,
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date = Date()
    ) async throws -> AIInsightsBundle {
        guard profile.aiDataConsentGranted else {
            throw AIInsightsError.consentRequired
        }

        let monthKey = VeyraDateFormatter.monthKey(for: referenceDate)

        // Attempt secure backend AI proxy when configured; never store AI keys in the iOS app.
        if configuration.isRemoteBackendConfigured {
            do {
                let remoteBundle = try await requestRemoteInsights(
                    profile: profile,
                    transactions: transactions,
                    budgets: budgets,
                    goals: goals,
                    referenceDate: referenceDate,
                    monthKey: monthKey
                )
                try cacheInsights(remoteBundle.insights, monthKey: monthKey)
                return remoteBundle
            } catch {
                PrivacyLogger.warning("Remote AI insights unavailable; using on-device ledger analysis.")
            }
        }

        let localBundle = engine.analyze(
            profile: profile,
            transactions: transactions,
            budgets: budgets,
            goals: goals,
            referenceDate: referenceDate
        )
        try cacheInsights(localBundle.insights, monthKey: monthKey)
        return localBundle
    }

    public func fetchCachedInsights(monthKey: String) async throws -> [AIInsight] {
        let descriptor = FetchDescriptor<AIInsightRecord>(
            predicate: #Predicate { $0.monthKey == monthKey && !$0.isDismissed },
            sortBy: [SortDescriptor(\.generatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map(DomainMappers.toDomain)
    }

    public func dismissInsight(id: UUID) async throws {
        let descriptor = FetchDescriptor<AIInsightRecord>(predicate: #Predicate { $0.id == id })
        if let record = try modelContext.fetch(descriptor).first {
            record.isDismissed = true
            try modelContext.save()
        }
    }

    private func cacheInsights(_ insights: [AIInsight], monthKey: String) throws {
        let existingDescriptor = FetchDescriptor<AIInsightRecord>(predicate: #Predicate { $0.monthKey == monthKey })
        let existing = try modelContext.fetch(existingDescriptor)
        for item in existing {
            modelContext.delete(item)
        }
        for insight in insights {
            let record = AIInsightRecord(
                id: insight.id,
                title: insight.title,
                summary: insight.summary,
                recommendation: insight.recommendation,
                severityRaw: insight.severity.rawValue,
                categoryTag: insight.categoryTag,
                generatedAt: insight.generatedAt,
                monthKey: insight.monthKey,
                isDismissed: insight.isDismissed
            )
            modelContext.insert(record)
        }
        try modelContext.save()
    }

    private func requestRemoteInsights(
        profile: UserProfile,
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date,
        monthKey: String
    ) async throws -> AIInsightsBundle {
        let snapshot = DashboardSummaryUseCase().computeSnapshot(
            transactions: transactions,
            budgets: budgets,
            goals: goals,
            referenceDate: referenceDate
        )

        struct RemoteAIRequest: Encodable {
            struct CategoryItem: Encodable { let category: String; let amount: Decimal }
            struct GoalItem: Encodable { let title: String; let currentAmount: Decimal; let targetAmount: Decimal }
            let currencyCode: String
            let totalIncome: Decimal
            let totalExpenses: Decimal
            let previousMonthExpenses: Decimal
            let categoryTotals: [CategoryItem]
            let savingsGoals: [GoalItem]
        }

        struct RemoteAIResponse: Decodable {
            struct InsightDTO: Decodable {
                let id: UUID
                let title: String
                let summary: String
                let recommendation: String
                let severity: String
                let categoryTag: String
            }
            let monthlySummary: String
            let insights: [InsightDTO]
        }

        let payload = RemoteAIRequest(
            currencyCode: profile.currencyCode,
            totalIncome: snapshot.monthlyIncome,
            totalExpenses: snapshot.monthlyExpenses,
            previousMonthExpenses: snapshot.previousMonthExpenses,
            categoryTotals: snapshot.categorySummary.map {
                RemoteAIRequest.CategoryItem(category: $0.category.name, amount: $0.amount)
            },
            savingsGoals: goals.map {
                RemoteAIRequest.GoalItem(title: $0.title, currentAmount: $0.currentAmount, targetAmount: $0.targetAmount)
            }
        )

        let encoder = JSONEncoder()
        let body = try encoder.encode(payload)
        let req = APIRequest(path: "/functions/v1/ai-insights", method: "POST", body: body, requiresAuth: true)
        let response = try await networkClient.send(req, responseType: RemoteAIResponse.self)

        let mapped = response.insights.map {
            AIInsight(
                id: $0.id,
                title: $0.title,
                summary: $0.summary,
                recommendation: $0.recommendation,
                severity: InsightSeverity(rawValue: $0.severity) ?? .advisory,
                categoryTag: $0.categoryTag,
                generatedAt: referenceDate,
                monthKey: monthKey
            )
        }
        return AIInsightsBundle(
            monthlySummary: response.monthlySummary,
            insights: mapped,
            sourceDescription: "VEYRA Cloud Intelligence",
            generatedAt: referenceDate
        )
    }
}
