//
//  Transaction.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum TransactionType: String, CaseIterable, Codable, Identifiable, Sendable {
    case income
    case expense

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .income: return "Income"
        case .expense: return "Expense"
        }
    }
}

public enum PaymentMethod: String, CaseIterable, Codable, Identifiable, Sendable {
    case card
    case upi
    case bankTransfer
    case cash
    case wallet

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .card: return "Card"
        case .upi: return "UPI"
        case .bankTransfer: return "Bank Transfer"
        case .cash: return "Cash"
        case .wallet: return "Digital Wallet"
        }
    }

    public var symbolName: String {
        switch self {
        case .card: return "creditcard"
        case .upi: return "qrcode"
        case .bankTransfer: return "building.columns"
        case .cash: return "banknote"
        case .wallet: return "wallet.pass"
        }
    }
}

public enum SyncStatus: String, Codable, Sendable {
    case synced
    case pendingUpload
    case pendingDelete
}

public struct TransactionCategory: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var symbolName: String
    public var hexColor: String
    public var kind: TransactionType
    public var isCustom: Bool
    public var sortOrder: Int

    public init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        hexColor: String,
        kind: TransactionType,
        isCustom: Bool = false,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.hexColor = hexColor
        self.kind = kind
        self.isCustom = isCustom
        self.sortOrder = sortOrder
    }

    public static let defaults: [TransactionCategory] = [
        TransactionCategory(name: "Salary", symbolName: "briefcase.fill", hexColor: "#01D175", kind: .income, sortOrder: 0),
        TransactionCategory(name: "Freelance", symbolName: "laptopcomputer", hexColor: "#14B8A6", kind: .income, sortOrder: 1),
        TransactionCategory(name: "Investments", symbolName: "chart.line.uptrend.xyaxis", hexColor: "#3B82F6", kind: .income, sortOrder: 2),
        TransactionCategory(name: "Housing & Rent", symbolName: "house.fill", hexColor: "#6366F1", kind: .expense, sortOrder: 3),
        TransactionCategory(name: "Groceries", symbolName: "cart.fill", hexColor: "#10B981", kind: .expense, sortOrder: 4),
        TransactionCategory(name: "Dining & Coffee", symbolName: "fork.knife", hexColor: "#F59E0B", kind: .expense, sortOrder: 5),
        TransactionCategory(name: "Transport", symbolName: "car.fill", hexColor: "#3B82F6", kind: .expense, sortOrder: 6),
        TransactionCategory(name: "Utilities", symbolName: "bolt.fill", hexColor: "#8B5CF6", kind: .expense, sortOrder: 7),
        TransactionCategory(name: "Subscriptions", symbolName: "repeat", hexColor: "#EC4899", kind: .expense, sortOrder: 8),
        TransactionCategory(name: "Healthcare", symbolName: "cross.case.fill", hexColor: "#EF4444", kind: .expense, sortOrder: 9),
        TransactionCategory(name: "Shopping", symbolName: "bag.fill", hexColor: "#0EA5E9", kind: .expense, sortOrder: 10)
    ]
}

public struct Transaction: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var amount: Decimal
    public var type: TransactionType
    public var category: TransactionCategory
    public var occurredAt: Date
    public var paymentMethod: PaymentMethod
    public var notes: String
    public var syncStatus: SyncStatus
    public var syncVersion: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Decimal,
        type: TransactionType,
        category: TransactionCategory,
        occurredAt: Date = Date(),
        paymentMethod: PaymentMethod = .card,
        notes: String = "",
        syncStatus: SyncStatus = .pendingUpload,
        syncVersion: Int = 1,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.type = type
        self.category = category
        self.occurredAt = occurredAt
        self.paymentMethod = paymentMethod
        self.notes = notes
        self.syncStatus = syncStatus
        self.syncVersion = syncVersion
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var signedAmount: Decimal {
        type == .income ? amount : -amount
    }
}

public enum TransactionSortOrder: String, CaseIterable, Identifiable, Sendable {
    case newestFirst
    case oldestFirst
    case highestAmount
    case lowestAmount

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .newestFirst: return "Newest First"
        case .oldestFirst: return "Oldest First"
        case .highestAmount: return "Highest Amount"
        case .lowestAmount: return "Lowest Amount"
        }
    }
}

public struct TransactionFilter: Equatable, Sendable {
    public var searchText: String
    public var type: TransactionType?
    public var categoryID: UUID?
    public var paymentMethod: PaymentMethod?
    public var startDate: Date?
    public var endDate: Date?
    public var sortOrder: TransactionSortOrder

    public init(
        searchText: String = "",
        type: TransactionType? = nil,
        categoryID: UUID? = nil,
        paymentMethod: PaymentMethod? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil,
        sortOrder: TransactionSortOrder = .newestFirst
    ) {
        self.searchText = searchText
        self.type = type
        self.categoryID = categoryID
        self.paymentMethod = paymentMethod
        self.startDate = startDate
        self.endDate = endDate
        self.sortOrder = sortOrder
    }
}
