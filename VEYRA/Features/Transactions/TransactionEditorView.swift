//
//  TransactionEditorView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct TransactionEditorView: View {
    @Environment(\.dismiss) private var dismiss

    private let financeRepository: FinanceRepositoryProtocol
    private let notificationService: NotificationServicing
    private let currencyCode: String
    private let existingTransaction: Transaction?
    private let onSaved: () -> Void

    @State private var title: String
    @State private var amountText: String
    @State private var type: TransactionType
    @State private var occurredAt: Date
    @State private var paymentMethod: PaymentMethod
    @State private var notes: String
    @State private var selectedCategory: TransactionCategory?
    @State private var categories: [TransactionCategory] = []

    @State private var isNewCategoryPresented = false
    @State private var customCategoryName = ""
    @State private var customCategorySymbol = "tag.fill"
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let categorySymbolChoices = [
        "tag.fill", "cart.fill", "fork.knife", "car.fill", "house.fill",
        "airplane", "gift.fill", "gamecontroller.fill", "book.fill", "bolt.fill"
    ]

    public init(
        financeRepository: FinanceRepositoryProtocol,
        notificationService: NotificationServicing,
        currencyCode: String,
        existingTransaction: Transaction?,
        onSaved: @escaping () -> Void
    ) {
        self.financeRepository = financeRepository
        self.notificationService = notificationService
        self.currencyCode = currencyCode
        self.existingTransaction = existingTransaction
        self.onSaved = onSaved

        _title = State(initialValue: existingTransaction?.title ?? "")
        _amountText = State(initialValue: existingTransaction.map { NSDecimalNumber(decimal: $0.amount).stringValue } ?? "")
        _type = State(initialValue: existingTransaction?.type ?? .expense)
        _occurredAt = State(initialValue: existingTransaction?.occurredAt ?? Date())
        _paymentMethod = State(initialValue: existingTransaction?.paymentMethod ?? .card)
        _notes = State(initialValue: existingTransaction?.notes ?? "")
        _selectedCategory = State(initialValue: existingTransaction?.category)
    }

    private var filteredCategories: [TransactionCategory] {
        categories.filter { $0.kind == type }
    }

    public var body: some View {
        NavigationStack {
            Form {
                if let errorMessage {
                    Section {
                        VeyraErrorBanner(message: errorMessage)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section("Type & Amount") {
                    Picker("Transaction Type", selection: $type) {
                        ForEach(TransactionType.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: type) { _, _ in
                        if selectedCategory?.kind != type {
                            selectedCategory = filteredCategories.first
                        }
                    }

                    TextField("Title (e.g. Grocery Store)", text: $title)
                    TextField("Amount (\(currencyCode))", text: $amountText)
                        .keyboardType(.decimalPad)
                }

                Section("Category") {
                    if filteredCategories.isEmpty {
                        Text("No categories yet")
                            .foregroundStyle(VeyraColors.textSecondary)
                    } else {
                        Picker("Category", selection: $selectedCategory) {
                            ForEach(filteredCategories) { cat in
                                Label(cat.name, systemImage: cat.symbolName)
                                    .tag(Optional(cat))
                            }
                        }
                    }

                    Button {
                        isNewCategoryPresented = true
                    } label: {
                        Label("Create Custom Category", systemImage: "plus.circle")
                            .foregroundStyle(VeyraColors.accentPrimary)
                    }
                }

                Section("Details") {
                    DatePicker("Date & Time", selection: $occurredAt)
                    Picker("Payment Method", selection: $paymentMethod) {
                        ForEach(PaymentMethod.allCases) { method in
                            Label(method.title, systemImage: method.symbolName).tag(method)
                        }
                    }
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle(existingTransaction == nil ? "Add Transaction" : "Edit Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await saveTransaction() }
                    }
                    .disabled(isSaving)
                }
            }
            .task {
                try? await financeRepository.seedDefaultCategoriesIfNeeded()
                categories = (try? await financeRepository.fetchCategories()) ?? TransactionCategory.defaults
                if selectedCategory == nil {
                    selectedCategory = filteredCategories.first
                }
            }
            .sheet(isPresented: $isNewCategoryPresented) {
                NavigationStack {
                    Form {
                        TextField("Category Name", text: $customCategoryName)
                        Picker("Icon", selection: $customCategorySymbol) {
                            ForEach(categorySymbolChoices, id: \.self) { symbol in
                                Label(symbol, systemImage: symbol).tag(symbol)
                            }
                        }
                    }
                    .navigationTitle("Custom Category")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { isNewCategoryPresented = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Add") {
                                Task { await addCustomCategory() }
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private func addCustomCategory() async {
        let name = customCategoryName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let newCat = TransactionCategory(
            name: name,
            symbolName: customCategorySymbol,
            hexColor: type == .income ? "#01D175" : "#3B82F6",
            kind: type,
            isCustom: true,
            sortOrder: categories.count + 1
        )
        try? await financeRepository.saveCategory(newCat)
        categories = (try? await financeRepository.fetchCategories()) ?? categories
        selectedCategory = newCat
        customCategoryName = ""
        isNewCategoryPresented = false
    }

    private func saveTransaction() async {
        errorMessage = nil
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            errorMessage = "Please enter a transaction title."
            return
        }
        guard let amount = InputValidator.parsePositiveAmount(amountText) else {
            errorMessage = "Please enter a valid positive amount."
            return
        }
        guard let category = selectedCategory ?? filteredCategories.first else {
            errorMessage = "Please select a category."
            return
        }

        isSaving = true
        defer { isSaving = false }

        let transaction = Transaction(
            id: existingTransaction?.id ?? UUID(),
            title: cleanTitle,
            amount: amount,
            type: type,
            category: category,
            occurredAt: occurredAt,
            paymentMethod: paymentMethod,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            syncStatus: .pendingUpload,
            syncVersion: (existingTransaction?.syncVersion ?? 0) + 1,
            createdAt: existingTransaction?.createdAt ?? Date(),
            updatedAt: Date()
        )

        do {
            try await financeRepository.saveTransaction(transaction)
            if type == .expense {
                await evaluateBudgetThresholds(for: occurredAt)
            }
            HapticFeedback.notify(.success)
            onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func evaluateBudgetThresholds(for date: Date) async {
        guard let profile = try? await financeRepository.fetchUserProfile(),
              profile.notificationPreferences.budgetThresholdsEnabled || profile.notificationPreferences.overspendingAlertsEnabled else {
            return
        }
        let cal = Calendar.current
        let month = cal.component(.month, from: date)
        let year = cal.component(.year, from: date)
        guard let budgets = try? await financeRepository.fetchBudgets(month: month, year: year),
              let txs = try? await financeRepository.fetchTransactions(filter: nil) else {
            return
        }

        let evaluated = BudgetProgressUseCase(calendar: cal).evaluate(budgets: budgets, transactions: txs)
        for item in evaluated {
            let pct = Int((item.utilizationRatio * 100).rounded())
            if item.healthState == .exceeded && profile.notificationPreferences.overspendingAlertsEnabled {
                await notificationService.scheduleBudgetAlert(budgetName: item.budget.name, percentUsed: pct, isOverspent: true)
            } else if item.healthState == .approachingLimit && profile.notificationPreferences.budgetThresholdsEnabled {
                await notificationService.scheduleBudgetAlert(budgetName: item.budget.name, percentUsed: pct, isOverspent: false)
            }
        }
    }
}
