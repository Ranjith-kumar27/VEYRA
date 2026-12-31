//
//  VEYRAWidgets.swift
//  VEYRAWidgets
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI
import WidgetKit

private struct VeyraWidgetSnapshot: Codable {
    let availableBalance: Decimal
    let monthlyExpenses: Decimal
    let budgetUtilization: Double
    let currencyCode: String
    let updatedAt: Date
}

private struct VeyraWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: VeyraWidgetSnapshot
}

private struct VeyraTimelineProvider: TimelineProvider {
    private let appGroup = (Bundle.main.infoDictionary?["VEYRA_APP_GROUP"] as? String) ?? "group.com.ranjithkumar.veyra.shared"
    private let key = "veyra.widget.financial_snapshot"

    func placeholder(in context: Context) -> VeyraWidgetEntry {
        VeyraWidgetEntry(
            date: Date(),
            snapshot: VeyraWidgetSnapshot(
                availableBalance: 94250,
                monthlyExpenses: 28400,
                budgetUtilization: 0.56,
                currencyCode: "INR",
                updatedAt: Date()
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (VeyraWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VeyraWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadEntry() -> VeyraWidgetEntry {
        if let defaults = UserDefaults(suiteName: appGroup),
           let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(VeyraWidgetSnapshot.self, from: data) {
            return VeyraWidgetEntry(date: Date(), snapshot: decoded)
        }
        return VeyraWidgetEntry(
            date: Date(),
            snapshot: VeyraWidgetSnapshot(
                availableBalance: 0,
                monthlyExpenses: 0,
                budgetUtilization: 0,
                currencyCode: "INR",
                updatedAt: Date()
            )
        )
    }
}

private struct VeyraWidgetView: View {
    let entry: VeyraWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("VEYRA")
                    .font(.caption.weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(Color(red: 1/255, green: 209/255, blue: 117/255))
                Spacer()
                Text("\(Int(min(max(entry.snapshot.budgetUtilization, 0), 1) * 100))% used")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.75))
            }

            Spacer()

            Text("Available Balance")
                .font(.caption2)
                .foregroundStyle(Color.white.opacity(0.7))

            Text(formatCurrency(entry.snapshot.availableBalance, code: entry.snapshot.currencyCode))
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            ProgressView(value: min(max(entry.snapshot.budgetUtilization, 0), 1))
                .tint(Color(red: 1/255, green: 209/255, blue: 117/255))
        }
        .padding()
        .containerBackground(for: .widget) {
            Color(red: 13/255, green: 21/255, blue: 42/255)
        }
    }

    private func formatCurrency(_ amount: Decimal, code: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? "\(code) \(amount)"
    }
}

@main
public struct VEYRAWidgets: Widget {
    public let kind: String = "VEYRABalanceWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VeyraTimelineProvider()) { entry in
            VeyraWidgetView(entry: entry)
        }
        .configurationDisplayName("VEYRA Balance & Budget")
        .description("View your available balance and monthly budget utilization at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
