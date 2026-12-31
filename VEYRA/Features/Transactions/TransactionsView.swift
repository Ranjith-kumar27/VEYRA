//
//  TransactionsView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct TransactionsView: View {
    @State private var viewModel: TransactionsViewModel
    @State private var selectedTransaction: Transaction?
    @State private var isFilterSheetPresented = false

    private let environment: AppEnvironment
    private let coordinator: AppCoordinator

    public init(environment: AppEnvironment, coordinator: AppCoordinator) {
        self.environment = environment
        self.coordinator = coordinator
        _viewModel = State(initialValue: TransactionsViewModel(financeRepository: environment.financeRepository))
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                VeyraColors.backgroundPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    filterBar

                    if let error = viewModel.errorMessage {
                        VeyraErrorBanner(message: error) {
                            Task { await viewModel.load() }
                        }
                        .padding(.horizontal, VeyraSpacing.md)
                        .padding(.top, VeyraSpacing.xs)
                    }

                    if viewModel.isLoading && viewModel.transactions.isEmpty {
                        VeyraLoadingSkeleton()
                            .padding(VeyraSpacing.md)
                        Spacer()
                    } else if viewModel.transactions.isEmpty {
                        ScrollView {
                            VeyraEmptyStateView(
                                icon: "tray.and.arrow.down",
                                title: "No Matching Transactions",
                                message: "Add a transaction or clear active filters to view your monthly history.",
                                actionTitle: "Add Transaction"
                            ) {
                                coordinator.isQuickAddTransactionPresented = true
                            }
                            .padding(VeyraSpacing.md)
                        }
                    } else {
                        List {
                            ForEach(viewModel.monthlySections) { section in
                                Section {
                                    ForEach(section.transactions) { tx in
                                        Button {
                                            selectedTransaction = tx
                                        } label: {
                                            TransactionRowView(transaction: tx, currencyCode: viewModel.currencyCode)
                                        }
                                        .listRowBackground(VeyraColors.surfacePrimary)
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                Task { await viewModel.delete(id: tx.id) }
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                    }
                                } header: {
                                    HStack {
                                        Text(section.monthTitle)
                                            .font(VeyraTypography.captionBold)
                                            .foregroundStyle(VeyraColors.textSecondary)
                                        Spacer()
                                        Text(VeyraCurrencyFormatter.format(section.totalNet, currencyCode: viewModel.currencyCode, showPlusSign: true))
                                            .font(VeyraTypography.numericCaption)
                                            .foregroundStyle(section.totalNet >= 0 ? VeyraColors.incomePositive : VeyraColors.expenseNegative)
                                    }
                                }
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .listStyle(.insetGrouped)
                    }
                }
            }
            .navigationTitle("Ledger")
            .searchable(text: $viewModel.filter.searchText, prompt: "Search merchant, category, notes")
            .onChange(of: viewModel.filter.searchText) { _, _ in
                Task { await viewModel.load() }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isFilterSheetPresented = true
                    } label: {
                        Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        coordinator.isQuickAddTransactionPresented = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .accessibilityLabel("Add Transaction")
                }
            }
            .task {
                await viewModel.load()
            }
            .onChange(of: coordinator.isQuickAddTransactionPresented) { _, presented in
                if !presented {
                    Task { await viewModel.load() }
                }
            }
            .sheet(item: $selectedTransaction) { transaction in
                TransactionDetailView(
                    transaction: transaction,
                    currencyCode: viewModel.currencyCode,
                    financeRepository: environment.financeRepository,
                    notificationService: environment.notificationService,
                    onChanged: {
                        Task { await viewModel.load() }
                    }
                )
            }
            .sheet(isPresented: $isFilterSheetPresented) {
                TransactionFilterSheet(
                    filter: $viewModel.filter,
                    categories: viewModel.categories,
                    onApply: {
                        isFilterSheetPresented = false
                        Task { await viewModel.load() }
                    },
                    onReset: {
                        isFilterSheetPresented = false
                        viewModel.clearFilters()
                    }
                )
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: VeyraSpacing.xs) {
                typeChip(title: "All", type: nil)
                typeChip(title: "Income", type: .income)
                typeChip(title: "Expense", type: .expense)

                Menu {
                    ForEach(TransactionSortOrder.allCases) { order in
                        Button {
                            viewModel.filter.sortOrder = order
                            Task { await viewModel.load() }
                        } label: {
                            HStack {
                                Text(order.title)
                                if viewModel.filter.sortOrder == order {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Label(viewModel.filter.sortOrder.title, systemImage: "arrow.up.arrow.down")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.textPrimary)
                        .padding(.horizontal, VeyraSpacing.sm)
                        .padding(.vertical, VeyraSpacing.xs)
                        .background(VeyraColors.surfacePrimary)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(VeyraColors.borderHairline, lineWidth: 1))
                }
            }
            .padding(.horizontal, VeyraSpacing.md)
            .padding(.vertical, VeyraSpacing.xs)
        }
    }

    private func typeChip(title: String, type: TransactionType?) -> some View {
        let isSelected = viewModel.filter.type == type
        return Button {
            viewModel.filter.type = type
            Task { await viewModel.load() }
        } label: {
            Text(title)
                .font(VeyraTypography.captionBold)
                .foregroundStyle(isSelected ? VeyraColors.brandMidnight : VeyraColors.textPrimary)
                .padding(.horizontal, VeyraSpacing.sm)
                .padding(.vertical, VeyraSpacing.xs)
                .background(isSelected ? VeyraColors.brandEmerald : VeyraColors.surfacePrimary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(isSelected ? VeyraColors.brandEmerald : VeyraColors.borderHairline, lineWidth: 1))
        }
    }
}

public struct TransactionRowView: View {
    public let transaction: Transaction
    public let currencyCode: String

    public init(transaction: Transaction, currencyCode: String) {
        self.transaction = transaction
        self.currencyCode = currencyCode
    }

    public var body: some View {
        HStack(spacing: VeyraSpacing.sm) {
            Image(systemName: transaction.category.symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color(hex: transaction.category.hexColor))
                .frame(width: 40, height: 40)
                .background(Color(hex: transaction.category.hexColor).opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(VeyraTypography.bodyMedium)
                    .foregroundStyle(VeyraColors.textPrimary)
                    .lineLimit(1)
                Text("\(transaction.category.name) • \(transaction.paymentMethod.title)")
                    .font(VeyraTypography.caption)
                    .foregroundStyle(VeyraColors.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                let sign = transaction.type == .income ? "+" : "-"
                Text("\(sign)\(VeyraCurrencyFormatter.format(transaction.amount, currencyCode: currencyCode))")
                    .font(VeyraTypography.numericBody)
                    .foregroundStyle(transaction.type == .income ? VeyraColors.incomePositive : VeyraColors.textPrimary)
                Text(VeyraDateFormatter.shortDate(transaction.occurredAt))
                    .font(VeyraTypography.caption)
                    .foregroundStyle(VeyraColors.textTertiary)
            }
        }
        .padding(.vertical, 2)
    }
}

private struct TransactionFilterSheet: View {
    @Binding var filter: TransactionFilter
    let categories: [TransactionCategory]
    let onApply: () -> Void
    let onReset: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Category") {
                    Picker("Category", selection: $filter.categoryID) {
                        Text("All Categories").tag(UUID?.none)
                        ForEach(categories) { category in
                            Text(category.name).tag(Optional(category.id))
                        }
                    }
                }
                Section("Payment Method") {
                    Picker("Method", selection: $filter.paymentMethod) {
                        Text("All Methods").tag(PaymentMethod?.none)
                        ForEach(PaymentMethod.allCases) { method in
                            Text(method.title).tag(Optional(method))
                        }
                    }
                }
                Section("Sort Order") {
                    Picker("Sort", selection: $filter.sortOrder) {
                        ForEach(TransactionSortOrder.allCases) { order in
                            Text(order.title).tag(order)
                        }
                    }
                }
            }
            .navigationTitle("Filter Ledger")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset", action: onReset)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply", action: onApply)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

public struct TransactionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false
    @State private var isDeleteConfirmPresented = false

    public let transaction: Transaction
    public let currencyCode: String
    public let financeRepository: FinanceRepositoryProtocol
    public let notificationService: NotificationServicing
    public let onChanged: () -> Void

    public var body: some View {
        NavigationStack {
            ZStack {
                VeyraColors.backgroundPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: VeyraSpacing.lg) {
                        VeyraCard(
                            padding: VeyraSpacing.lg,
                            backgroundColor: VeyraColors.heroCardBackground,
                            borderColor: VeyraColors.heroCardBorder
                        ) {
                            VStack(alignment: .leading, spacing: VeyraSpacing.xs) {
                                VeyraBadge(
                                    transaction.type.title.uppercased(),
                                    foreground: transaction.type == .income ? VeyraColors.brandEmerald : VeyraColors.expenseNegative,
                                    background: Color.white.opacity(0.1)
                                )
                                Text(VeyraCurrencyFormatter.format(transaction.amount, currencyCode: currencyCode))
                                    .font(VeyraTypography.heroBalance)
                                    .foregroundStyle(VeyraColors.brandPureWhite)
                                Text(transaction.title)
                                    .font(VeyraTypography.headline)
                                    .foregroundStyle(Color.white.opacity(0.85))
                            }
                        }

                        VeyraCard {
                            VStack(spacing: VeyraSpacing.sm) {
                                detailRow("Category", value: transaction.category.name)
                                Divider()
                                detailRow("Date & Time", value: VeyraDateFormatter.dateTime(transaction.occurredAt))
                                Divider()
                                detailRow("Payment Method", value: transaction.paymentMethod.title)
                                Divider()
                                detailRow("Sync Status", value: transaction.syncStatus == .synced ? "Synced" : "Saved Offline")
                                if !transaction.notes.isEmpty {
                                    Divider()
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Notes")
                                            .font(VeyraTypography.captionBold)
                                            .foregroundStyle(VeyraColors.textSecondary)
                                        Text(transaction.notes)
                                            .font(VeyraTypography.body)
                                            .foregroundStyle(VeyraColors.textPrimary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }

                        HStack(spacing: VeyraSpacing.sm) {
                            VeyraSecondaryButton("Edit", icon: "pencil") {
                                isEditing = true
                            }
                            Button(role: .destructive) {
                                isDeleteConfirmPresented = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                                    .font(VeyraTypography.headline)
                                    .frame(maxWidth: .infinity, minHeight: 50)
                                    .background(VeyraColors.expenseNegative.opacity(0.14))
                                    .foregroundStyle(VeyraColors.expenseNegative)
                                    .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous))
                            }
                        }
                    }
                    .padding(VeyraSpacing.md)
                }
            }
            .navigationTitle("Transaction Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $isEditing) {
                TransactionEditorView(
                    financeRepository: financeRepository,
                    notificationService: notificationService,
                    currencyCode: currencyCode,
                    existingTransaction: transaction,
                    onSaved: {
                        onChanged()
                        dismiss()
                    }
                )
            }
            .confirmationDialog("Delete Transaction?", isPresented: $isDeleteConfirmPresented, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    Task {
                        try? await financeRepository.deleteTransaction(id: transaction.id)
                        onChanged()
                        dismiss()
                    }
                }
            } message: {
                Text("This permanently removes \"\(transaction.title)\" from your ledger.")
            }
        }
    }

    private func detailRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(VeyraTypography.callout)
                .foregroundStyle(VeyraColors.textSecondary)
            Spacer()
            Text(value)
                .font(VeyraTypography.bodyMedium)
                .foregroundStyle(VeyraColors.textPrimary)
        }
    }
}
