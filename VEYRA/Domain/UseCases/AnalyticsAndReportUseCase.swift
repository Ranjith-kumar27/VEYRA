//
//  AnalyticsAndReportUseCase.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import UIKit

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
            let netDouble = NSDecimalNumber(decimal: netSavings).doubleValue
            let incDouble = NSDecimalNumber(decimal: totalIncome).doubleValue
            savingsRate = (netDouble / incDouble) * 100.0
        } else {
            savingsRate = 0
        }

        // Category breakdown
        var categoryMap: [UUID: (TransactionCategory, Decimal)] = [:]
        for tx in filtered where tx.type == .expense {
            if let existing = categoryMap[tx.category.id] {
                categoryMap[tx.category.id] = (existing.0, existing.1 + tx.amount)
            } else {
                categoryMap[tx.category.id] = (tx.category, tx.amount)
            }
        }
        let expDouble = max(NSDecimalNumber(decimal: totalExpenses).doubleValue, 0.0001)
        let breakdown = categoryMap.values
            .map { cat, amt in
                let pct = totalExpenses > 0 ? (NSDecimalNumber(decimal: amt).doubleValue / expDouble) * 100.0 : 0
                return CategorySpendingTotal(category: cat, amount: amt, percentage: pct)
            }
            .sorted { $0.amount > $1.amount }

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
            let safeTitle = escapeCSV(tx.title)
            let safeCategory = escapeCSV(tx.category.name)
            let safeNotes = escapeCSV(tx.notes)
            let amountStr = NSDecimalNumber(decimal: tx.amount).stringValue
            rows.append("\(dateStr),\(safeTitle),\(safeCategory),\(tx.type.rawValue),\(amountStr),\(currencyCode),\(tx.paymentMethod.title),\(safeNotes)")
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
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        return renderer.pdfData { context in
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
            let periodText = "Prepared for \(ownerName) • \(VeyraDateFormatter.shortDate(report.startDate)) – \(VeyraDateFormatter.shortDate(report.endDate))"
            periodText.draw(at: CGPoint(x: margin, y: yPos), withAttributes: subAttrs)
            yPos += 30

            "Summary".draw(at: CGPoint(x: margin, y: yPos), withAttributes: sectionAttrs)
            yPos += 20
            let summaryLines = [
                "Total Income: \(VeyraCurrencyFormatter.format(report.totalIncome, currencyCode: currencyCode))",
                "Total Expenses: \(VeyraCurrencyFormatter.format(report.totalExpenses, currencyCode: currencyCode))",
                "Net Savings: \(VeyraCurrencyFormatter.format(report.netSavings, currencyCode: currencyCode)) (\(String(format: "%.1f", report.savingsRate))%)"
            ]
            for line in summaryLines {
                line.draw(at: CGPoint(x: margin, y: yPos), withAttributes: bodyAttrs)
                yPos += 18
            }

            yPos += 16
            "Top Spending Categories".draw(at: CGPoint(x: margin, y: yPos), withAttributes: sectionAttrs)
            yPos += 20
            for item in report.categoryBreakdown.prefix(8) {
                let row = "\(item.category.name): \(VeyraCurrencyFormatter.format(item.amount, currencyCode: currencyCode)) (\(String(format: "%.1f", item.percentage))%)"
                row.draw(at: CGPoint(x: margin, y: yPos), withAttributes: bodyAttrs)
                yPos += 17
            }

            yPos += 16
            "Recent Transactions".draw(at: CGPoint(x: margin, y: yPos), withAttributes: sectionAttrs)
            yPos += 20
            for tx in transactions.prefix(15) {
                if yPos > 740 { break }
                let sign = tx.type == .income ? "+" : "-"
                let row = "\(VeyraDateFormatter.shortDate(tx.occurredAt))  •  \(tx.title)  •  \(sign)\(VeyraCurrencyFormatter.format(tx.amount, currencyCode: currencyCode))"
                row.draw(at: CGPoint(x: margin, y: yPos), withAttributes: bodyAttrs)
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
            let start = calendar.date(from: comps) ?? referenceDate
            return (start, endOfDay)
        case .yearly:
            let comps = calendar.dateComponents([.year], from: referenceDate)
            let start = calendar.date(from: comps) ?? referenceDate
            return (start, endOfDay)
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
            let limitDays = 31
            var count = 0
            while cursor <= endDate && count < limitDays {
                let nextDay = calendar.date(byAdding: .day, value: 1, to: cursor) ?? cursor
                let dayTxs = transactions.filter { $0.occurredAt >= cursor && $0.occurredAt < nextDay }
                let inc = dayTxs.filter { $0.type == .income }.reduce(Decimal.zero) { $0 + $1.amount }
                let exp = dayTxs.filter { $0.type == .expense }.reduce(Decimal.zero) { $0 + $1.amount }
                let label = cursor.formatted(.dateTime.weekday(.abbreviated))
                points.append(CashFlowPoint(label: label, date: cursor, income: inc, expenses: exp))
                cursor = nextDay
                count += 1
            }
            return points

        case .monthly:
            // Weekly buckets within month
            var buckets: [Int: (Decimal, Decimal, Date)] = [:]
            for tx in transactions {
                let weekOfMonth = calendar.component(.weekOfMonth, from: tx.occurredAt)
                var current = buckets[weekOfMonth] ?? (.zero, .zero, tx.occurredAt)
                if tx.type == .income { current.0 += tx.amount } else { current.1 += tx.amount }
                buckets[weekOfMonth] = current
            }
            return (1...5).compactMap { week in
                let entry = buckets[week] ?? (.zero, .zero, startDate)
                return CashFlowPoint(label: "W\(week)", date: entry.2, income: entry.0, expenses: entry.1)
            }

        case .yearly:
            let year = calendar.component(.year, from: startDate)
            return (1...12).compactMap { month in
                var comps = DateComponents()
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
                let label = monthDate.formatted(.dateTime.month(.abbreviated))
                return CashFlowPoint(label: label, date: monthDate, income: inc, expenses: exp)
            }
        }
    }

    private func escapeCSV(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
