//
//  LocalFinancialInsightEngine.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

/// Deterministic financial analysis engine driven strictly by the user's real persisted records.
/// Used offline and as a transparent baseline alongside backend AI proxy summaries.
public struct LocalFinancialInsightEngine: Sendable {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func analyze(
        profile: UserProfile,
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date = Date()
    ) -> AIInsightsBundle {
        let monthKey = VeyraDateFormatter.monthKey(for: referenceDate, calendar: calendar)
        let currentMonth = calendar.component(.month, from: referenceDate)
        let currentYear = calendar.component(.year, from: referenceDate)

        let monthTxs = transactions.filter {
            calendar.component(.month, from: $0.occurredAt) == currentMonth &&
            calendar.component(.year, from: $0.occurredAt) == currentYear
        }

        let income = monthTxs.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
        let expenses = monthTxs.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
        let currency = profile.currencyCode

        var insights: [AIInsight] = []

        // 1. Empty data check (never fabricate numbers)
        if monthTxs.isEmpty {
            return AIInsightsBundle(
                monthlySummary: "No transactions recorded for \(VeyraDateFormatter.monthYear(referenceDate)) yet. Add income or expenses to unlock personalized insights.",
                insights: [
                    AIInsight(
                        title: "Ready for Your First Entry",
                        summary: "VEYRA analyzes your actual transactions and budgets once activity is recorded.",
                        recommendation: "Log your regular monthly expenses or income to generate spending benchmarks.",
                        severity: .advisory,
                        categoryTag: "Getting Started",
                        monthKey: monthKey
                    )
                ],
                sourceDescription: "On-Device Ledger Analysis",
                generatedAt: referenceDate
            )
        }

        // 2. Budget overruns & threshold warnings
        let budgetProgress = BudgetProgressUseCase(calendar: calendar).evaluate(budgets: budgets, transactions: transactions)
        for item in budgetProgress {
            let pct = Int((item.utilizationRatio * 100).rounded())
            if item.healthState == .exceeded {
                let overage = item.spentAmount - item.budget.limitAmount
                insights.append(AIInsight(
                    title: "\(item.budget.name) Budget Exceeded",
                    summary: "Spending reached \(VeyraCurrencyFormatter.format(item.spentAmount, currencyCode: currency)) (\(pct)% of your \(VeyraCurrencyFormatter.format(item.budget.limitAmount, currencyCode: currency)) limit).",
                    recommendation: "Reducing discretionary spend in \(item.budget.name) by \(VeyraCurrencyFormatter.format(overage, currencyCode: currency)) brings this category back on plan.",
                    severity: .warning,
                    categoryTag: item.budget.name,
                    monthKey: monthKey
                ))
            } else if item.healthState == .approachingLimit {
                insights.append(AIInsight(
                    title: "Approaching \(item.budget.name) Limit",
                    summary: "You have used \(pct)% of your \(item.budget.name) budget with \(VeyraCurrencyFormatter.format(item.remainingAmount, currencyCode: currency)) left.",
                    recommendation: "Pace remaining purchases in \(item.budget.name) through month-end to stay within budget.",
                    severity: .advisory,
                    categoryTag: item.budget.name,
                    monthKey: monthKey
                ))
            }
        }

        // 3. Unusual spending spike compared to prior 3-month average per category
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -3, to: referenceDate) ?? referenceDate
        let priorExpenses = transactions.filter {
            $0.type == .expense &&
            $0.occurredAt >= threeMonthsAgo &&
            !(calendar.component(.month, from: $0.occurredAt) == currentMonth &&
              calendar.component(.year, from: $0.occurredAt) == currentYear)
        }
        var currentByCat: [String: Decimal] = [:]
        for tx in monthTxs where tx.type == .expense {
            currentByCat[tx.category.name, default: .zero] += tx.amount
        }
        var priorByCat: [String: (total: Decimal, months: Set<String>)] = [:]
        for tx in priorExpenses {
            let key = VeyraDateFormatter.monthKey(for: tx.occurredAt, calendar: calendar)
            var entry = priorByCat[tx.category.name] ?? (.zero, [])
            entry.total += tx.amount
            entry.months.insert(key)
            priorByCat[tx.category.name] = entry
        }
        for (catName, currentAmount) in currentByCat {
            if let prior = priorByCat[catName], !prior.months.isEmpty {
                let avg = NSDecimalNumber(decimal: prior.total).doubleValue / Double(prior.months.count)
                let cur = NSDecimalNumber(decimal: currentAmount).doubleValue
                if avg > 0 && cur > avg * 1.35 {
                    let spikePct = Int((((cur - avg) / avg) * 100).rounded())
                    insights.append(AIInsight(
                        title: "Unusual Spike in \(catName)",
                        summary: "\(catName) spending is \(spikePct)% above your recent monthly average of \(VeyraCurrencyFormatter.format(Decimal(avg), currencyCode: currency)).",
                        recommendation: "Review recent \(catName) transactions to confirm whether this was a one-time expense or recurring creep.",
                        severity: .warning,
                        categoryTag: catName,
                        monthKey: monthKey
                    ))
                }
            }
        }

        // 4. Savings rate & opportunity evaluation
        let netSavings = income - expenses
        if income > 0 {
            let rate = (NSDecimalNumber(decimal: netSavings).doubleValue / NSDecimalNumber(decimal: income).doubleValue) * 100.0
            if rate >= profile.savingsTargetPercentage {
                insights.append(AIInsight(
                    title: "Strong Savings Momentum",
                    summary: "You retained \(String(format: "%.1f", rate))% of your income this month (\(VeyraCurrencyFormatter.format(netSavings, currencyCode: currency))).",
                    recommendation: "Consider allocating surplus cash flow directly toward your highest-priority savings goal.",
                    severity: .positive,
                    categoryTag: "Savings",
                    monthKey: monthKey
                ))
            } else if netSavings > 0 {
                let targetAmount = income * Decimal(profile.savingsTargetPercentage / 100.0)
                let gap = max(0, targetAmount - netSavings)
                insights.append(AIInsight(
                    title: "Savings Opportunity Identified",
                    summary: "Your current savings rate is \(String(format: "%.1f", rate))%, below your \(Int(profile.savingsTargetPercentage))% target.",
                    recommendation: "Trimming \(VeyraCurrencyFormatter.format(gap, currencyCode: currency)) from top discretionary categories closes your monthly savings gap.",
                    severity: .advisory,
                    categoryTag: "Savings",
                    monthKey: monthKey
                ))
            } else {
                insights.append(AIInsight(
                    title: "Monthly Deficit Warning",
                    summary: "Expenses (\(VeyraCurrencyFormatter.format(expenses, currencyCode: currency))) currently exceed recorded income (\(VeyraCurrencyFormatter.format(income, currencyCode: currency))).",
                    recommendation: "Pause non-essential spending or verify if recurring income entries still need to be logged.",
                    severity: .warning,
                    categoryTag: "Cash Flow",
                    monthKey: monthKey
                ))
            }
        }

        // 5. Active savings goal progress highlight
        if let topGoal = goals.first(where: { !$0.isCompleted }) {
            let pct = Int((topGoal.progressRatio * 100).rounded())
            insights.append(AIInsight(
                title: "\(topGoal.title) Progress: \(pct)%",
                summary: "You have saved \(VeyraCurrencyFormatter.format(topGoal.currentAmount, currencyCode: currency)) toward your \(VeyraCurrencyFormatter.format(topGoal.targetAmount, currencyCode: currency)) target.",
                recommendation: "Remaining needed: \(VeyraCurrencyFormatter.format(topGoal.remainingAmount, currencyCode: currency)) by \(VeyraDateFormatter.shortDate(topGoal.targetDate)).",
                severity: .positive,
                categoryTag: "Goals",
                monthKey: monthKey
            ))
        }

        let summaryText: String
        if income > 0 {
            let rate = (NSDecimalNumber(decimal: netSavings).doubleValue / NSDecimalNumber(decimal: income).doubleValue) * 100.0
            summaryText = "In \(VeyraDateFormatter.monthYear(referenceDate)), you earned \(VeyraCurrencyFormatter.format(income, currencyCode: currency)) and spent \(VeyraCurrencyFormatter.format(expenses, currencyCode: currency)), retaining \(String(format: "%.1f", rate))% of income."
        } else {
            summaryText = "You have recorded \(VeyraCurrencyFormatter.format(expenses, currencyCode: currency)) in expenses across \(monthTxs.count) transactions in \(VeyraDateFormatter.monthYear(referenceDate))."
        }

        return AIInsightsBundle(
            monthlySummary: summaryText,
            insights: insights,
            sourceDescription: "On-Device Ledger Analysis",
            generatedAt: referenceDate
        )
    }
}
