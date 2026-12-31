//
//  NotificationService.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import UserNotifications

public struct NotificationPreferences: Codable, Equatable, Sendable {
    public var budgetThresholdsEnabled: Bool
    public var overspendingAlertsEnabled: Bool
    public var goalRemindersEnabled: Bool
    public var monthlySummaryEnabled: Bool

    public init(
        budgetThresholdsEnabled: Bool = true,
        overspendingAlertsEnabled: Bool = true,
        goalRemindersEnabled: Bool = true,
        monthlySummaryEnabled: Bool = true
    ) {
        self.budgetThresholdsEnabled = budgetThresholdsEnabled
        self.overspendingAlertsEnabled = overspendingAlertsEnabled
        self.goalRemindersEnabled = goalRemindersEnabled
        self.monthlySummaryEnabled = monthlySummaryEnabled
    }
}

public protocol NotificationServicing: Sendable {
    func requestPermission() async -> Bool
    func scheduleBudgetAlert(budgetName: String, percentUsed: Int, isOverspent: Bool) async
    func scheduleGoalCompletion(goalTitle: String) async
    func scheduleMonthlySummaryReminder(enabled: Bool) async
}

public final class NotificationService: NotificationServicing, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    public init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    public func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            PrivacyLogger.warning("Notification authorization failed.")
            return false
        }
    }

    public func scheduleBudgetAlert(budgetName: String, percentUsed: Int, isOverspent: Bool) async {
        let content = UNMutableNotificationContent()
        content.title = isOverspent ? "Budget Exceeded: \(budgetName)" : "Budget Alert: \(budgetName)"
        content.body = isOverspent
            ? "You have reached \(percentUsed)% of your \(budgetName) limit."
            : "You have used \(percentUsed)% of your \(budgetName) budget."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let id = "veyra.budget.\(budgetName.lowercased().replacingOccurrences(of: " ", with: "_"))"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        try? await center.add(request)
    }

    public func scheduleGoalCompletion(goalTitle: String) async {
        let content = UNMutableNotificationContent()
        content.title = "Savings Goal Reached"
        content.body = "Congratulations — you reached 100% of your \(goalTitle) goal."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "veyra.goal.complete.\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    public func scheduleMonthlySummaryReminder(enabled: Bool) async {
        let identifier = "veyra.monthly.summary"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard enabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Monthly Financial Summary Ready"
        content.body = "Open VEYRA to review your monthly cash flow, budgets, and AI insights."
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.day = 1
        dateComponents.hour = 9
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try? await center.add(request)
    }
}
