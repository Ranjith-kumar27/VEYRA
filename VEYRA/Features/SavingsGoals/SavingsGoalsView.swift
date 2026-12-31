//
//  SavingsGoalsView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct SavingsGoalsView: View {
    @State private var viewModel: SavingsGoalsViewModel
    @State private var isNewGoalPresented = false
    @State private var selectedGoalForContribution: SavingsGoal?
    @State private var selectedGoalForHistory: SavingsGoal?

    public init(
        financeRepository: FinanceRepositoryProtocol,
        notificationService: NotificationServicing
    ) {
        _viewModel = State(
            initialValue: SavingsGoalsViewModel(
                financeRepository: financeRepository,
                notificationService: notificationService
            )
        )
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
                if let error = viewModel.errorMessage {
                    VeyraErrorBanner(message: error) {
                        Task { await viewModel.load() }
                    }
                }

                HStack {
                    Text("Savings Goals")
                        .font(VeyraTypography.headline)
                        .foregroundStyle(VeyraColors.textPrimary)
                    Spacer()
                    Button {
                        isNewGoalPresented = true
                    } label: {
                        Label("New Goal", systemImage: "plus.circle.fill")
                            .font(VeyraTypography.subheadline)
                            .foregroundStyle(VeyraColors.accentPrimary)
                    }
                }

                if viewModel.isLoading && viewModel.goals.isEmpty {
                    VeyraLoadingSkeleton()
                } else if viewModel.goals.isEmpty {
                    VeyraEmptyStateView(
                        icon: "target",
                        title: "No Savings Goals Yet",
                        message: "Create targeted milestones like an Emergency Reserve, Home Down Payment, or Travel Fund.",
                        actionTitle: "Create Savings Goal"
                    ) {
                        isNewGoalPresented = true
                    }
                } else {
                    ForEach(viewModel.goals) { goal in
                        goalCard(goal)
                    }
                }
            }
            .padding(VeyraSpacing.md)
        }
        .background(VeyraColors.backgroundPrimary)
        .task {
            await viewModel.load()
        }
        .sheet(isPresented: $isNewGoalPresented) {
            GoalEditorSheet(currencyCode: viewModel.currencyCode) { title, target, targetDate, symbol, notes in
                try await viewModel.createGoal(
                    title: title,
                    targetAmount: target,
                    targetDate: targetDate,
                    symbolName: symbol,
                    notes: notes
                )
            }
        }
        .sheet(item: $selectedGoalForContribution) { goal in
            ContributionSheet(goal: goal, currencyCode: viewModel.currencyCode) { amount, note in
                try await viewModel.contribute(amount: amount, note: note, to: goal)
            }
        }
        .sheet(item: $selectedGoalForHistory) { goal in
            GoalDetailHistorySheet(goal: goal, currencyCode: viewModel.currencyCode)
        }
    }

    private func goalCard(_ goal: SavingsGoal) -> some View {
        let pct = Int((goal.progressRatio * 100).rounded())
        return VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                HStack {
                    Image(systemName: goal.symbolName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(VeyraColors.accentPrimary)
                        .frame(width: 40, height: 40)
                        .background(VeyraColors.accentPrimarySoft)
                        .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(goal.title)
                            .font(VeyraTypography.headline)
                            .foregroundStyle(VeyraColors.textPrimary)
                        Text("Target \(VeyraDateFormatter.shortDate(goal.targetDate))")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.textSecondary)
                    }
                    Spacer()

                    if goal.isCompleted {
                        VeyraBadge("Completed")
                    } else {
                        Text("\(pct)%")
                            .font(VeyraTypography.numericBody)
                            .foregroundStyle(VeyraColors.accentPrimary)
                    }
                }

                VeyraProgressBar(progress: goal.progressRatio, tint: VeyraColors.accentPrimary, height: 10)

                HStack {
                    Text(VeyraCurrencyFormatter.format(goal.currentAmount, currencyCode: viewModel.currencyCode))
                        .font(VeyraTypography.numericBody)
                        .foregroundStyle(VeyraColors.textPrimary)
                    Text("of \(VeyraCurrencyFormatter.format(goal.targetAmount, currencyCode: viewModel.currencyCode))")
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.textSecondary)
                    Spacer()
                }

                HStack(spacing: VeyraSpacing.sm) {
                    Button {
                        selectedGoalForContribution = goal
                    } label: {
                        Label("Add Funds", systemImage: "plus")
                            .font(VeyraTypography.captionBold)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(VeyraColors.accentPrimarySoft)
                            .foregroundStyle(VeyraColors.accentPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))
                    }

                    Button {
                        selectedGoalForHistory = goal
                    } label: {
                        Label("History (\(goal.contributions.count))", systemImage: "clock")
                            .font(VeyraTypography.captionBold)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(VeyraColors.surfaceSubtle)
                            .foregroundStyle(VeyraColors.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))
                    }

                    Button(role: .destructive) {
                        Task { await viewModel.deleteGoal(id: goal.id) }
                    } label: {
                        Image(systemName: "trash")
                            .font(VeyraTypography.captionBold)
                            .frame(width: 36, height: 36)
                            .background(VeyraColors.expenseNegative.opacity(0.12))
                            .foregroundStyle(VeyraColors.expenseNegative)
                            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))
                    }
                }
            }
        }
    }
}

private struct GoalEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currencyCode: String
    let onSave: (String, Decimal, Date, String, String) async throws -> Void

    @State private var title = ""
    @State private var targetText = ""
    @State private var targetDate = Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date()
    @State private var symbolName = "shield.checkered"
    @State private var notes = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    private let symbols = ["shield.checkered", "house.fill", "airplane", "car.fill", "graduationcap.fill", "banknote"]

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage {
                    Section { VeyraErrorBanner(message: errorMessage) }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                Section("Goal") {
                    TextField("Goal Title", text: $title)
                    TextField("Target Amount (\(currencyCode))", text: $targetText)
                        .keyboardType(.decimalPad)
                    DatePicker("Target Date", selection: $targetDate, in: Date()..., displayedComponents: .date)
                    Picker("Icon", selection: $symbolName) {
                        ForEach(symbols, id: \.self) { symbol in
                            Label(symbol, systemImage: symbol).tag(symbol)
                        }
                    }
                    TextField("Notes (optional)", text: $notes)
                }
            }
            .navigationTitle("New Savings Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { Task { await save() } }.disabled(isSaving)
                }
            }
        }
    }

    private func save() async {
        errorMessage = nil
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            errorMessage = "Please enter a goal title."
            return
        }
        guard let target = InputValidator.parsePositiveAmount(targetText) else {
            errorMessage = "Please enter a valid positive target amount."
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await onSave(cleanTitle, target, targetDate, symbolName, notes)
            HapticFeedback.notify(.success)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ContributionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let goal: SavingsGoal
    let currencyCode: String
    let onContribute: (Decimal, String) async throws -> Void

    @State private var amountText = ""
    @State private var note = ""
    @State private var errorMessage: String?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage {
                    Section { VeyraErrorBanner(message: errorMessage) }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                Section("Contribute to \(goal.title)") {
                    TextField("Amount (\(currencyCode))", text: $amountText)
                        .keyboardType(.decimalPad)
                    TextField("Note (optional)", text: $note)
                }
            }
            .navigationTitle("Add Contribution")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { Task { await save() } }.disabled(isSaving)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() async {
        errorMessage = nil
        guard let amount = InputValidator.parsePositiveAmount(amountText) else {
            errorMessage = "Please enter a valid positive contribution amount."
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await onContribute(amount, note)
            HapticFeedback.notify(.success)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct GoalDetailHistorySheet: View {
    @Environment(\.dismiss) private var dismiss
    let goal: SavingsGoal
    let currencyCode: String

    var body: some View {
        NavigationStack {
            List {
                if goal.contributions.isEmpty {
                    Text("No contributions recorded yet.")
                        .foregroundStyle(VeyraColors.textSecondary)
                } else {
                    ForEach(goal.contributions) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.note.isEmpty ? "Goal Contribution" : item.note)
                                    .font(VeyraTypography.bodyMedium)
                                Text(VeyraDateFormatter.dateTime(item.contributedAt))
                                    .font(VeyraTypography.caption)
                                    .foregroundStyle(VeyraColors.textSecondary)
                            }
                            Spacer()
                            Text("+\(VeyraCurrencyFormatter.format(item.amount, currencyCode: currencyCode))")
                                .font(VeyraTypography.numericBody)
                                .foregroundStyle(VeyraColors.incomePositive)
                        }
                    }
                }
            }
            .navigationTitle(goal.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
