//
//  AIInsight.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum InsightSeverity: String, Codable, Sendable {
    case positive
    case advisory
    case warning
}

public struct AIInsight: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var summary: String
    public var recommendation: String
    public var severity: InsightSeverity
    public var categoryTag: String
    public var generatedAt: Date
    public var monthKey: String
    public var isDismissed: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        summary: String,
        recommendation: String,
        severity: InsightSeverity,
        categoryTag: String,
        generatedAt: Date = Date(),
        monthKey: String,
        isDismissed: Bool = false
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.recommendation = recommendation
        self.severity = severity
        self.categoryTag = categoryTag
        self.generatedAt = generatedAt
        self.monthKey = monthKey
        self.isDismissed = isDismissed
    }
}

public struct AIInsightsBundle: Equatable, Codable, Sendable {
    public let monthlySummary: String
    public let insights: [AIInsight]
    public let sourceDescription: String
    public let generatedAt: Date
}

public enum AnalyticsTimeframe: String, CaseIterable, Identifiable, Sendable {
    case weekly
    case monthly
    case yearly
    case custom

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .weekly: return "Week"
        case .monthly: return "Month"
        case .yearly: return "Year"
        case .custom: return "Custom"
        }
    }
}

public struct CategorySpendingTotal: Identifiable, Equatable, Sendable {
    public let category: TransactionCategory
    public let amount: Decimal
    public let percentage: Double

    public var id: UUID { category.id }
}

public struct CashFlowPoint: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let label: String
    public let date: Date
    public let income: Decimal
    public let expenses: Decimal

    public var netSavings: Decimal {
        income - expenses
    }

    public init(id: UUID = UUID(), label: String, date: Date, income: Decimal, expenses: Decimal) {
        self.id = id
        self.label = label
        self.date = date
        self.income = income
        self.expenses = expenses
    }
}

public struct AnalyticsReport: Equatable, Sendable {
    public let timeframe: AnalyticsTimeframe
    public let startDate: Date
    public let endDate: Date
    public let totalIncome: Decimal
    public let totalExpenses: Decimal
    public let netSavings: Decimal
    public let savingsRate: Double
    public let categoryBreakdown: [CategorySpendingTotal]
    public let cashFlowSeries: [CashFlowPoint]
}
