//
//  WidgetSnapshotStore.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import WidgetKit

public struct WidgetFinancialSnapshot: Codable, Sendable {
    public let availableBalance: Decimal
    public let monthlyExpenses: Decimal
    public let budgetUtilization: Double
    public let currencyCode: String
    public let updatedAt: Date

    public init(
        availableBalance: Decimal,
        monthlyExpenses: Decimal,
        budgetUtilization: Double,
        currencyCode: String,
        updatedAt: Date = Date()
    ) {
        self.availableBalance = availableBalance
        self.monthlyExpenses = monthlyExpenses
        self.budgetUtilization = budgetUtilization
        self.currencyCode = currencyCode
        self.updatedAt = updatedAt
    }
}

public enum WidgetSnapshotStore {
    private static let snapshotKey = "veyra.widget.financial_snapshot"

    public static func save(_ snapshot: WidgetFinancialSnapshot, appGroup: String) {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let data = try? JSONEncoder().encode(snapshot) else {
            return
        }
        defaults.set(data, forKey: snapshotKey)
        WidgetCenter.shared.reloadAllTimelines()
    }

    public static func load(appGroup: String) -> WidgetFinancialSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let data = defaults.data(forKey: snapshotKey) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetFinancialSnapshot.self, from: data)
    }
}
