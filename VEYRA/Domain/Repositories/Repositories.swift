//
//  Repositories.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct AuthSession: Equatable, Sendable {
    public let userID: UUID
    public let email: String
    public let expiresAt: Date
}

public protocol AuthRepositoryProtocol: Sendable {
    func currentSession() async -> AuthSession?
    func signUp(email: String, password: String, fullName: String) async throws -> AuthSession
    func signIn(email: String, password: String) async throws -> AuthSession
    func requestPasswordReset(email: String) async throws
    func logout() async throws
    func deleteAccount() async throws
}

public protocol FinanceRepositoryProtocol: Sendable {
    // Profile
    func fetchUserProfile() async throws -> UserProfile?
    func saveUserProfile(_ profile: UserProfile) async throws

    // Categories
    func fetchCategories() async throws -> [TransactionCategory]
    func saveCategory(_ category: TransactionCategory) async throws
    func seedDefaultCategoriesIfNeeded() async throws

    // Transactions
    func fetchTransactions(filter: TransactionFilter?) async throws -> [Transaction]
    func saveTransaction(_ transaction: Transaction) async throws
    func deleteTransaction(id: UUID) async throws

    // Budgets
    func fetchBudgets(month: Int, year: Int) async throws -> [Budget]
    func fetchAllBudgets() async throws -> [Budget]
    func saveBudget(_ budget: Budget) async throws
    func deleteBudget(id: UUID) async throws

    // Savings Goals
    func fetchSavingsGoals() async throws -> [SavingsGoal]
    func saveSavingsGoal(_ goal: SavingsGoal) async throws
    func addContribution(_ contribution: GoalContribution, toGoalID goalID: UUID) async throws -> SavingsGoal
    func deleteSavingsGoal(id: UUID) async throws

    // Sync & Reset
    func syncPendingChanges() async throws -> Int
    func purgeAllLocalData() async throws
}

public protocol AIInsightsRepositoryProtocol: Sendable {
    func generateInsights(
        profile: UserProfile,
        transactions: [Transaction],
        budgets: [Budget],
        goals: [SavingsGoal],
        referenceDate: Date
    ) async throws -> AIInsightsBundle

    func fetchCachedInsights(monthKey: String) async throws -> [AIInsight]
    func dismissInsight(id: UUID) async throws
}
