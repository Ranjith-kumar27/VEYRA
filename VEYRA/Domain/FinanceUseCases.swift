//
//  FinanceUseCases.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import UIKit

public struct DashboardSnapshot: Equatable, Sendable {
    public let totalAvailableBalance: Decimal
    public let monthlyIncome: Decimal
    public let monthlyExpenses: Decimal
    public let totalSavings: Decimal
    public let previousMonthExpenses: Decimal
    public let expenseChangePercent: Double?
    public let overallBudgetUtilization: Double
    public let recentTransactions: [Transaction]
    public let categorySummary: [CategorySpendingTotal]
}

public struct DashboardSummaryUseCase: Sendable {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func computeSnapshot(
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date = Date()
    ) -> DashboardSnapshot {
        let totalIncomeAllTime = transactions.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
        let totalExpenseAllTime = transactions.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
        let availableBalance = totalIncomeAllTime - totalExpenseAllTime

        let currentMonth = calendar.component(.month, from: referenceDate)
        let currentYear = calendar.component(.year, from: referenceDate)

        let currentMonthTransactions = transactions.filter {
            calendar.component(.month, from: $0.occurredAt) == currentMonth &&
            calendar.component(.year, from: $0.occurredAt) == currentYear
        }

        let monthlyIncome = currentMonthTransactions.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
        let monthlyExpenses = currentMonthTransactions.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }

        let prevDate = calendar.date(byAdding: .month, value: -1, to: referenceDate) ?? referenceDate
        let prevMonth = calendar.component(.month, from: prevDate)
        let prevYear = calendar.component(.year, from: prevDate)

        let previousMonthExpenses = transactions.filter {
            $0.type == .expense &&
            calendar.component(.month, from: $0.occurredAt) == prevMonth &&
            calendar.component(.year, from: $0.occurredAt) == prevYear
        }.reduce(Decimal.zero) { $0 + $1.amount }

        let expenseChangePercent: Double?
        if previousMonthExpenses > 0 {
            let diff = NSDecimalNumber(decimal: monthlyExpenses - previousMonthExpenses).doubleValue
            let prev = NSDecimalNumber(decimal: previousMonthExpenses).doubleValue
            expenseChangePercent = (diff / prev) * 100.0
        } else {
            expenseChangePercent = nil
        }

        let totalSavings = goals.reduce(Decimal.zero) { $0 + $1.currentAmount }
        let monthBudgets = budgets.filter { $0.month == currentMonth && $0.year == currentYear }
        let totalBudgetLimit: Decimal
        if let overallBudget = monthBudgets.first(where: { $0.category == nil }) {
            totalBudgetLimit = overallBudget.limitAmount
        } else {
            totalBudgetLimit = monthBudgets.reduce(Decimal.zero) { $0 + $1.limitAmount }
        }

        let utilization: Double
        if totalBudgetLimit > 0 {
            utilization = NSDecimalNumber(decimal: monthlyExpenses).doubleValue /
                NSDecimalNumber(decimal: totalBudgetLimit).doubleValue
        } else if monthlyIncome > 0 {
            utilization = NSDecimalNumber(decimal: monthlyExpenses).doubleValue /
                NSDecimalNumber(decimal: monthlyIncome).doubleValue
        } else {
            utilization = 0
        }

        var grouped: [UUID: (TransactionCategory, Decimal)] = [:]
        for tx in currentMonthTransactions where tx.type == .expense {
            if let existing = grouped[tx.category.id] {
                grouped[tx.category.id] = (existing.0, existing.1 + tx.amount)
            } else {
                grouped[tx.category.id] = (tx.category, tx.amount)
            }
        }

        let totalExpenseDouble = max(NSDecimalNumber(decimal: monthlyExpenses).doubleValue, 0.0001)
        let categorySummary = grouped.values.map { category, amount in
            let pct = monthlyExpenses > 0 ? (NSDecimalNumber(decimal: amount).doubleValue / totalExpenseDouble) * 100.0 : 0
            return CategorySpendingTotal(category: category, amount: amount, percentage: pct)
        }.sorted { $0.amount > $1.amount }

        let recentTransactions = Array(transactions.sorted { $0.occurredAt > $1.occurredAt }.prefix(6))

        return DashboardSnapshot(
            totalAvailableBalance: availableBalance,
            monthlyIncome: monthlyIncome,
            monthlyExpenses: monthlyExpenses,
            totalSavings: totalSavings,
            previousMonthExpenses: previousMonthExpenses,
            expenseChangePercent: expenseChangePercent,
            overallBudgetUtilization: max(0, utilization),
            recentTransactions: recentTransactions,
            categorySummary: categorySummary
        )
    }
}

public struct BudgetProgressUseCase: Sendable {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func evaluate(budgets: [Budget], transactions: [Transaction]) -> [BudgetProgress] {
        budgets.map { budget in
            let matchingExpenses = transactions.filter { tx in
                guard tx.type == .expense else { return false }
                let txMonth = calendar.component(.month, from: tx.occurredAt)
                let txYear = calendar.component(.year, from: tx.occurredAt)
                guard txMonth == budget.month && txYear == budget.year else { return false }
                if let category = budget.category {
                    return tx.category.id == category.id
                }
                return true
            }
            let spent = matchingExpenses.reduce(Decimal.zero) { $0 + $1.amount }
            return BudgetProgress(budget: budget, spentAmount: spent)
        }.sorted { $0.utilizationRatio > $1.utilizationRatio }
    }
}

public struct AnalyticsAndReportUseCase: Sendable {
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public func buildReport(
        transactions: [Transaction],
        timeframe: AnalyticsTimeframe,
        customStart: Date? = nil,
        customEnd: Date? = nil,
        referenceDate: Date = Date()
    ) -> AnalyticsReport {
        let (startDate, endDate) = resolveDateRange(
            timeframe: timeframe,
            customStart: customStart,
            customEnd: customEnd,
            referenceDate: referenceDate
        )

        let filtered = transactions.filter { $0.occurredAt >= startDate && $0.occurredAt <= endDate }
        let totalIncome = filtered.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
        let totalExpenses = filtered.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
        let netSavings = totalIncome - totalExpenses

        let savingsRate: Double
        if totalIncome > 0 {
            savingsRate = (NSDecimalNumber(decimal: netSavings).doubleValue /
                           NSDecimalNumber(decimal: totalIncome).doubleValue) * 100.0
        } else {
            savingsRate = 0
        }

        var categoryMap: [UUID: (TransactionCategory, Decimal)] = [:]
        for tx in filtered where tx.type == .expense {
            if let existing = categoryMap[tx.category.id] {
                categoryMap[tx.category.id] = (existing.0, existing.1 + tx.amount)
            } else {
                categoryMap[tx.category.id] = (tx.category, tx.amount)
            }
        }
        let expDouble = max(NSDecimalNumber(decimal: totalExpenses).doubleValue, 0.0001)
        let breakdown = categoryMap.values.map { cat, amt in
            let pct = totalExpenses > 0 ? (NSDecimalNumber(decimal: amt).doubleValue / expDouble) * 100.0 : 0
            return CategorySpendingTotal(category: cat, amount: amt, percentage: pct)
        }.sorted { $0.amount > $1.amount }

        let series = buildCashFlowSeries(
            transactions: filtered,
            timeframe: timeframe,
            startDate: startDate,
            endDate: endDate
        )

        return AnalyticsReport(
            timeframe: timeframe,
            startDate: startDate,
            endDate: endDate,
            totalIncome: totalIncome,
            totalExpenses: totalExpenses,
            netSavings: netSavings,
            savingsRate: savingsRate,
            categoryBreakdown: breakdown,
            cashFlowSeries: series
        )
    }

    public func generateCSV(transactions: [Transaction], currencyCode: String) -> String {
        var rows = ["Date,Title,Category,Type,Amount,Currency,Payment Method,Notes"]
        let isoFormatter = ISO8601DateFormatter()
        for tx in transactions.sorted(by: { $0.occurredAt > $1.occurredAt }) {
            let dateStr = isoFormatter.string(from: tx.occurredAt)
            let amountStr = NSDecimalNumber(decimal: tx.amount).stringValue
            rows.append("\(dateStr),\(escapeCSV(tx.title)),\(escapeCSV(tx.category.name)),\(tx.type.rawValue),\(amountStr),\(currencyCode),\(tx.paymentMethod.title),\(escapeCSV(tx.notes))")
        }
        return rows.joined(separator: "\n")
    }

    public func generatePDFData(
        report: AnalyticsReport,
        transactions: [Transaction],
        currencyCode: String,
        ownerName: String
    ) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        return UIGraphicsPDFRenderer(bounds: pageRect).pdfData { context in
            context.beginPage()
            let margin: CGFloat = 40
            var yPos: CGFloat = 44

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 22, weight: .bold),
                .foregroundColor: UIColor(red: 13/255, green: 21/255, blue: 42/255, alpha: 1)
            ]
            let subAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.darkGray
            ]
            let sectionAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14, weight: .semibold),
                .foregroundColor: UIColor(red: 13/255, green: 21/255, blue: 42/255, alpha: 1)
            ]
            let bodyAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.black
            ]

            "VEYRA Financial Report".draw(at: CGPoint(x: margin, y: yPos), withAttributes: titleAttrs)
            yPos += 28
            "Prepared for \(ownerName) • \(VeyraDateFormatter.shortDate(report.startDate)) – \(VeyraDateFormatter.shortDate(report.endDate))"
                .draw(at: CGPoint(x: margin, y: yPos), withAttributes: subAttrs)
            yPos += 30

            "Summary".draw(at: CGPoint(x: margin, y: yPos), withAttributes: sectionAttrs)
            yPos += 20
            let lines = [
                "Total Income: \(VeyraCurrencyFormatter.format(report.totalIncome, currencyCode: currencyCode))",
                "Total Expenses: \(VeyraCurrencyFormatter.format(report.totalExpenses, currencyCode: currencyCode))",
                "Net Savings: \(VeyraCurrencyFormatter.format(report.netSavings, currencyCode: currencyCode)) (\(String(format: "%.1f", report.savingsRate))%)"
            ]
            for line in lines {
                line.draw(at: CGPoint(x: margin, y: yPos), withAttributes: bodyAttrs)
                yPos += 18
            }

            yPos += 16
            "Top Spending Categories".draw(at: CGPoint(x: margin, y: yPos), withAttributes: sectionAttrs)
            yPos += 20
            for item in report.categoryBreakdown.prefix(8) {
                "\(item.category.name): \(VeyraCurrencyFormatter.format(item.amount, currencyCode: currencyCode)) (\(String(format: "%.1f", item.percentage))%)"
                    .draw(at: CGPoint(x: margin, y: yPos), withAttributes: bodyAttrs)
                yPos += 17
            }

            yPos += 16
            "Recent Transactions".draw(at: CGPoint(x: margin, y: yPos), withAttributes: sectionAttrs)
            yPos += 20
            for tx in transactions.prefix(15) where yPos <= 740 {
                let sign = tx.type == .income ? "+" : "-"
                "\(VeyraDateFormatter.shortDate(tx.occurredAt))  •  \(tx.title)  •  \(sign)\(VeyraCurrencyFormatter.format(tx.amount, currencyCode: currencyCode))"
                    .draw(at: CGPoint(x: margin, y: yPos), withAttributes: bodyAttrs)
                yPos += 16
            }
        }
    }

    private func resolveDateRange(
        timeframe: AnalyticsTimeframe,
        customStart: Date?,
        customEnd: Date?,
        referenceDate: Date
    ) -> (Date, Date) {
        let endOfDay = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: referenceDate) ?? referenceDate
        switch timeframe {
        case .weekly:
            let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: referenceDate)) ?? referenceDate
            return (start, endOfDay)
        case .monthly:
            let comps = calendar.dateComponents([.year, .month], from: referenceDate)
            return (calendar.date(from: comps) ?? referenceDate, endOfDay)
        case .yearly:
            let comps = calendar.dateComponents([.year], from: referenceDate)
            return (calendar.date(from: comps) ?? referenceDate, endOfDay)
        case .custom:
            let start = calendar.startOfDay(for: customStart ?? referenceDate)
            let end = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: customEnd ?? referenceDate) ?? endOfDay
            return (min(start, end), max(start, end))
        }
    }

    private func buildCashFlowSeries(
        transactions: [Transaction],
        timeframe: AnalyticsTimeframe,
        startDate: Date,
        endDate: Date
    ) -> [CashFlowPoint] {
        switch timeframe {
        case .weekly, .custom:
            var points: [CashFlowPoint] = []
            var cursor = calendar.startOfDay(for: startDate)
            var count = 0
            while cursor <= endDate && count < 31 {
                let nextDay = calendar.date(byAdding: .day, value: 1, to: cursor) ?? cursor
                let dayTxs = transactions.filter { $0.occurredAt >= cursor && $0.occurredAt < nextDay }
                let inc = dayTxs.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
                let exp = dayTxs.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
                points.append(CashFlowPoint(label: cursor.formatted(.dateTime.weekday(.abbreviated)), date: cursor, income: inc, expenses: exp))
                cursor = nextDay
                count += 1
            }
            return points
        case .monthly:
            var buckets: [Int: (Decimal, Decimal, Date)] = [:]
            for tx in transactions {
                let week = calendar.component(.weekOfMonth, from: tx.occurredAt)
                var current = buckets[week] ?? (.zero, .zero, tx.occurredAt)
                if tx.type == .income { current.0 += tx.amount } else { current.1 += tx.amount }
                buckets[week] = current
            }
            return (1...5).map { week in
                let entry = buckets[week] ?? (.zero, .zero, startDate)
                return CashFlowPoint(label: "W\(week)", date: entry.2, income: entry.0, expenses: entry.1)
            }
        case .yearly:
            let year = calendar.component(.year, from: startDate)
            return (1...12).compactMap { month in
                var comps = DateComponents(year: year, month: month, day: 1)
                comps.year = year
                comps.month = month
                comps.day = 1
                guard let monthDate = calendar.date(from: comps) else { return nil }
                let monthTxs = transactions.filter {
                    calendar.component(.month, from: $0.occurredAt) == month &&
                    calendar.component(.year, from: $0.occurredAt) == year
                }
                let inc = monthTxs.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
                let exp = monthTxs.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
                return CashFlowPoint(label: monthDate.formatted(.dateTime.month(.abbreviated)), date: monthDate, income: inc, expenses: exp)
            }
        }
    }

    private func escapeCSV(_ value: String) -> String {
        "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}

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
        let currency = profile.currencyCode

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

        let income = monthTxs.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
        let expenses = monthTxs.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
        var insights: [AIInsight] = []

        for item in BudgetProgressUseCase(calendar: calendar).evaluate(budgets: budgets, transactions: transactions) {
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

        let threeMonthsAgo = calendar.date(byAdding: .month, value: -3, to: referenceDate) ?? referenceDate
        let priorExpenses = transactions.filter {
            $0.type == .expense &&
            $0.occurredAt >= threeMonthsAgo &&
            !(calendar.component(.month, from: $0.occurredAt) == currentMonth &&
              calendar.component(.year, from: $0.occurredAt) == currentYear)
        }
        var currentByCat: [String: Decimal] = [:]
        for tx in monthTxs where tx.type == .expense { currentByCat[tx.category.name, default: .zero] += tx.amount }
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
                    summary: "Expenses (\(VeyraCurrencyFormatter.format(expenses, currencyCode: currency))) exceed recorded income (\(VeyraCurrencyFormatter.format(income, currencyCode: currency))).",
                    recommendation: "Pause non-essential spending or verify if recurring income entries still need to be logged.",
                    severity: .warning,
                    categoryTag: "Cash Flow",
                    monthKey: monthKey
                ))
            }
        }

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

        let summaryText = income > 0
            ? "In \(VeyraDateFormatter.monthYear(referenceDate)), you earned \(VeyraCurrencyFormatter.format(income, currencyCode: currency)) and spent \(VeyraCurrencyFormatter.format(expenses, currencyCode: currency))."
            : "You recorded \(VeyraCurrencyFormatter.format(expenses, currencyCode: currency)) in expenses across \(monthTxs.count) transactions."

        return AIInsightsBundle(
            monthlySummary: summaryText,
            insights: insights,
            sourceDescription: "On-Device Ledger Analysis",
            generatedAt: referenceDate
        )
    }
}
