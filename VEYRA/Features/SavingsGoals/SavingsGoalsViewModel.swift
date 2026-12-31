//
//  SavingsGoalsViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

@MainActor
@Observable
public final class SavingsGoalsViewModel {
    public var goals: [SavingsGoal] = []
    public var currencyCode: String = "INR"
    public var isLoading = false
    public var errorMessage: String?

    private let financeRepository: FinanceRepositoryProtocol
    private let notificationService: NotificationServicing

    public init(
        financeRepository: FinanceRepositoryProtocol,
        notificationService: NotificationServicing
    ) {
        self.financeRepository = financeRepository
        self.notificationService = notificationService
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let profileTask = financeRepository.fetchUserProfile()
            async let goalsTask = financeRepository.fetchSavingsGoals()
            let (profile, loadedGoals) = try await (profileTask, goalsTask)
            self.currencyCode = profile?.currencyCode ?? "INR"
            self.goals = loadedGoals
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func createGoal(
        title: String,
        targetAmount: Decimal,
        targetDate: Date,
        symbolName: String,
        notes: String
    ) async throws {
        let goal = SavingsGoal(
            title: title,
            targetAmount: targetAmount,
            currentAmount: 0,
            targetDate: targetDate,
            symbolName: symbolName,
            notes: notes
        )
        try await financeRepository.saveSavingsGoal(goal)
        await load()
    }

    public func contribute(amount: Decimal, note: String, to goal: SavingsGoal) async throws {
        let wasCompleted = goal.isCompleted
        let contribution = GoalContribution(amount: amount, contributedAt: Date(), note: note)
        let updated = try await financeRepository.addContribution(contribution, toGoalID: goal.id)

        if !wasCompleted && updated.isCompleted {
            let profile = try? await financeRepository.fetchUserProfile()
            if profile?.notificationPreferences.goalRemindersEnabled ?? true {
                await notificationService.scheduleGoalCompletion(goalTitle: updated.title)
            }
        }
        await load()
    }

    public func deleteGoal(id: UUID) async {
        do {
            try await financeRepository.deleteSavingsGoal(id: id)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
