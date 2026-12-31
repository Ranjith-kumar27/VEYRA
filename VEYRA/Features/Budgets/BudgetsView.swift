//
//  BudgetsView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct BudgetsView: View {
    @State private var viewModel: BudgetsViewModel
    @State private var isEditorPresented = false
    @State private var editingBudget: Budget?

    public init(financeRepository: FinanceRepositoryProtocol) {
        _viewModel = State(initialValue: BudgetsViewModel(financeRepository: financeRepository))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
                monthSelectorCard

                if let error = viewModel.errorMessage {
                    VeyraErrorBanner(message: error) {
                        Task { await viewModel.load() }
                    }
                }

                if !viewModel.overspentBudgets.isEmpty {
                    overspendingAlertCard
                }

                monthlyComparisonCard

                HStack {
                    Text("Active Budgets")
                        .font(VeyraTypography.headline)
                        .foregroundStyle(VeyraColors.textPrimary)
                    Spacer()
                    Button {
                        editingBudget = nil
                        isEditorPresented = true
                    } label: {
                        Label("New Budget", systemImage: "plus.circle.fill")
                            .font(VeyraTypography.subheadline)
                            .foregroundStyle(VeyraColors.accentPrimary)
                    }
                }

                if viewModel.isLoading && viewModel.budgetProgressList.isEmpty {
                    VeyraLoadingSkeleton()
                } else if viewModel.budgetProgressList.isEmpty {
                    VeyraEmptyStateView(
                        icon: "chart.pie",
                        title: "No Budgets for \(VeyraDateFormatter.monthYear(viewModel.selectedDate))",
                        message: "Create an overall monthly cap or category-specific spending limit to track utilization.",
                        actionTitle: "Create Budget"
                    ) {
                        editingBudget = nil
                        isEditorPresented = true
                    }
                } else {
                    ForEach(viewModel.budgetProgressList) { item in
                        budgetRowCard(item)
                    }
                }
            }
            .padding(VeyraSpacing.md)
        }
        .background(VeyraColors.backgroundPrimary)
        .task {
            await viewModel.load()
        }
        .sheet(isPresented: $isEditorPresented) {
            BudgetEditorSheet(
                categories: viewModel.expenseCategories,
                currencyCode: viewModel.currencyCode,
                existingBudget: editingBudget,
                onSave: { name, limit, threshold, category in
                    try await viewModel.saveBudget(
                        id: editingBudget?.id,
                        name: name,
                        limit: limit,
                        threshold: threshold,
                        category: category
                    )
                }
            )
        }
    }

    private var monthSelectorCard: some View {
        VeyraCard(padding: VeyraSpacing.sm) {
            HStack {
                Button {
                    viewModel.shiftMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .padding(VeyraSpacing.xs)
                }
                Spacer()
                Text(VeyraDateFormatter.monthYear(viewModel.selectedDate))
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                Spacer()
                Button {
                    viewModel.shiftMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .padding(VeyraSpacing.xs)
                }
            }
        }
    }

    private var overspendingAlertCard: some View {
        VeyraCard(
            backgroundColor: VeyraColors.expenseNegative.opacity(0.10),
            borderColor: VeyraColors.expenseNegative.opacity(0.35)
        ) {
            HStack(alignment: .top, spacing: VeyraSpacing.sm) {
                Image(systemName: "exclamationmark.octagon.fill")
                    .foregroundStyle(VeyraColors.expenseNegative)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Overspending Alert")
                        .font(VeyraTypography.headline)
                        .foregroundStyle(VeyraColors.textPrimary)
                    let names = viewModel.overspentBudgets.map(\.budget.name).joined(separator: ", ")
                    Text("Limit exceeded in: \(names).")
                        .font(VeyraTypography.callout)
                        .foregroundStyle(VeyraColors.textSecondary)
                }
            }
        }
    }

    private var monthlyComparisonCard: some View {
        let comp = viewModel.comparison
        return VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                Text("Monthly Budget Comparison")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("This Month")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.textSecondary)
                        Text(VeyraCurrencyFormatter.compact(comp.currentMonthTotalSpent, currencyCode: viewModel.currencyCode))
                            .font(VeyraTypography.numericTitle)
                            .foregroundStyle(VeyraColors.textPrimary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Last Month")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.textSecondary)
                        Text(VeyraCurrencyFormatter.compact(comp.previousMonthTotalSpent, currencyCode: viewModel.currencyCode))
                            .font(VeyraTypography.numericTitle)
                            .foregroundStyle(VeyraColors.textSecondary)
                    }
                }
            }
        }
    }

    private func budgetRowCard(_ item: BudgetProgress) -> some View {
        let tint: Color
        switch item.healthState {
        case .onTrack: tint = VeyraColors.accentPrimary
        case .approachingLimit: tint = VeyraColors.warningAmber
        case .exceeded: tint = VeyraColors.expenseNegative
        }

        return VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.budget.name)
                            .font(VeyraTypography.headline)
                            .foregroundStyle(VeyraColors.textPrimary)
                        Text(item.budget.category?.name ?? "Overall Monthly Limit")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.textSecondary)
                    }
                    Spacer()
                    Menu {
                        Button("Edit") {
                            editingBudget = item.budget
                            isEditorPresented = true
                        }
                        Button("Delete", role: .destructive) {
                            Task { await viewModel.deleteBudget(id: item.budget.id) }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                            .foregroundStyle(VeyraColors.textSecondary)
                    }
                }

                VeyraProgressBar(progress: item.utilizationRatio, tint: tint, height: 10)

                HStack {
                    Text("Spent: \(VeyraCurrencyFormatter.format(item.spentAmount, currencyCode: viewModel.currencyCode))")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.textSecondary)
                    Spacer()
                    if item.remainingAmount >= 0 {
                        Text("Left: \(VeyraCurrencyFormatter.format(item.remainingAmount, currencyCode: viewModel.currencyCode))")
                            .font(VeyraTypography.captionBold)
                            .foregroundStyle(tint)
                    } else {
                        Text("Over by \(VeyraCurrencyFormatter.format(-item.remainingAmount, currencyCode: viewModel.currencyCode))")
                            .font(VeyraTypography.captionBold)
                            .foregroundStyle(VeyraColors.expenseNegative)
                    }
                }
            }
        }
    }
}

private struct BudgetEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let categories: [TransactionCategory]
    let currencyCode: String
    let existingBudget: Budget?
    let onSave: (String, Decimal, Double, TransactionCategory?) async throws -> Void

    @State private var name: String
    @State private var limitText: String
    @State private var alertThreshold: Double
    @State private var selectedCategory: TransactionCategory?
    @State private var errorMessage: String?
    @State private var isSaving = false

    init(
        categories: [TransactionCategory],
        currencyCode: String,
        existingBudget: Budget?,
        onSave: @escaping (String, Decimal, Double, TransactionCategory?) async throws -> Void
    ) {
        self.categories = categories
        self.currencyCode = currencyCode
        self.existingBudget = existingBudget
        self.onSave = onSave
        _name = State(initialValue: existingBudget?.name ?? "")
        _limitText = State(initialValue: existingBudget.map { NSDecimalNumber(decimal: $0.limitAmount).stringValue } ?? "")
        _alertThreshold = State(initialValue: existingBudget?.alertThresholdPercent ?? 0.80)
        _selectedCategory = State(initialValue: existingBudget?.category)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage {
                    Section {
                        VeyraErrorBanner(message: errorMessage)
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section("Budget Details") {
                    TextField("Budget Name", text: $name)
                    TextField("Monthly Limit (\(currencyCode))", text: $limitText)
                        .keyboardType(.decimalPad)
                    Picker("Scope", selection: $selectedCategory) {
                        Text("Overall Monthly Budget").tag(TransactionCategory?.none)
                        ForEach(categories) { cat in
                            Label(cat.name, systemImage: cat.symbolName).tag(Optional(cat))
                        }
                    }
                    .onChange(of: selectedCategory) { _, newCat in
                        if name.isEmpty, let newCat {
                            name = newCat.name
                        }
                    }
                }

                Section("Overspending Alert Threshold") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Notify me at")
                            Spacer()
                            Text("\(Int(alertThreshold * 100))%")
                                .font(VeyraTypography.numericBody)
                                .foregroundStyle(VeyraColors.accentPrimary)
                        }
                        Slider(value: $alertThreshold, in: 0.5...0.95, step: 0.05)
                            .tint(VeyraColors.accentPrimary)
                    }
                }
            }
            .navigationTitle(existingBudget == nil ? "Create Budget" : "Edit Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(isSaving)
                }
            }
        }
    }

    private func save() async {
        errorMessage = nil
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            errorMessage = "Please enter a budget name."
            return
        }
        guard let limit = InputValidator.parsePositiveAmount(limitText) else {
            errorMessage = "Please enter a valid positive limit."
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await onSave(cleanName, limit, alertThreshold, selectedCategory)
            HapticFeedback.notify(.success)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
