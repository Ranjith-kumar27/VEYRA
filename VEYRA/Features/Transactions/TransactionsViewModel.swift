//
//  TransactionsViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public struct MonthlyTransactionSection: Identifiable, Equatable {
    public let id: String
    public let monthTitle: String
    public let transactions: [Transaction]
    public let totalNet: Decimal
}

@MainActor
@Observable
public final class TransactionsViewModel {
    public var transactions: [Transaction] = []
    public var categories: [TransactionCategory] = []
    public var currencyCode: String = "INR"
    public var filter = TransactionFilter()
    public var isLoading = false
    public var errorMessage: String?

    private let financeRepository: FinanceRepositoryProtocol

    public init(financeRepository: FinanceRepositoryProtocol) {
        self.financeRepository = financeRepository
    }

    public var monthlySections: [MonthlyTransactionSection] {
        let grouped = Dictionary(grouping: transactions) { tx in
            VeyraDateFormatter.monthKey(for: tx.occurredAt)
        }
        return grouped.keys.sorted(by: >).map { key in
            let items = grouped[key] ?? []
            let title = items.first.map { VeyraDateFormatter.monthYear($0.occurredAt) } ?? key
            let net = items.reduce(Decimal.zero) { $0 + $1.signedAmount }
            return MonthlyTransactionSection(id: key, monthTitle: title, transactions: items, totalNet: net)
        }
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let profileTask = financeRepository.fetchUserProfile()
            async let categoriesTask = financeRepository.fetchCategories()
            async let txTask = financeRepository.fetchTransactions(filter: filter)

            let (profile, loadedCategories, loadedTransactions) = try await (profileTask, categoriesTask, txTask)
            self.currencyCode = profile?.currencyCode ?? "INR"
            self.categories = loadedCategories
            self.transactions = loadedTransactions
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func delete(id: UUID) async {
        do {
            try await financeRepository.deleteTransaction(id: id)
            HapticFeedback.notify(.success)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func clearFilters() {
        filter = TransactionFilter()
        Task { await load() }
    }
}
