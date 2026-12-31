//
//  DashboardView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Charts
import SwiftUI

public struct DashboardView: View {
    @State private var viewModel: DashboardViewModel
    private let environment: AppEnvironment
    private let coordinator: AppCoordinator

    public init(environment: AppEnvironment, coordinator: AppCoordinator) {
        self.environment = environment
        self.coordinator = coordinator
        _viewModel = State(
            initialValue: DashboardViewModel(
                financeRepository: environment.financeRepository,
                aiInsightsRepository: environment.aiInsightsRepository
            )
        )
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                VeyraColors.backgroundPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
                        headerSection

                        if let error = viewModel.errorMessage {
                            VeyraErrorBanner(message: error) {
                                Task { await viewModel.load() }
                            }
                        }

                        if viewModel.isLoading && viewModel.snapshot == nil {
                            VeyraLoadingSkeleton()
                        } else if let snapshot = viewModel.snapshot {
                            heroBalanceCard(snapshot)
                            quickActionsRow
                            metricsGrid(snapshot)
                            budgetUtilizationCard(snapshot)
                            if let insight = viewModel.topInsight {
                                insightHighlightCard(insight)
                            }
                            if !snapshot.categorySummary.isEmpty {
                                spendingBreakdownCard(snapshot)
                            }
                            recentTransactionsSection(snapshot)
                        }
                    }
                    .padding(VeyraSpacing.md)
                }
                .refreshable {
                    await viewModel.load()
                }
            }
            .navigationBarHidden(true)
            .task {
                await viewModel.load()
            }
            .onChange(of: coordinator.isQuickAddTransactionPresented) { _, presented in
                if !presented {
                    Task { await viewModel.load() }
                }
            }
        }
    }

    private var headerSection: some View {
        HStack(spacing: VeyraSpacing.sm) {
            VeyraBrandMark(size: 40, cornerRadius: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.greetingText)
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                Text(VeyraDateFormatter.monthYear(Date()))
                    .font(VeyraTypography.caption)
                    .foregroundStyle(VeyraColors.textSecondary)
            }
            Spacer()
            Button {
                coordinator.isQuickAddTransactionPresented = true
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(VeyraColors.accentPrimary)
            }
            .accessibilityLabel("Add Transaction")
            .accessibilityIdentifier("dashboard.quick_add")
        }
    }

    private func heroBalanceCard(_ snapshot: DashboardSnapshot) -> some View {
        VeyraCard(
            padding: VeyraSpacing.lg,
            backgroundColor: VeyraColors.heroCardBackground,
            borderColor: VeyraColors.heroCardBorder
        ) {
            VStack(alignment: .leading, spacing: VeyraSpacing.md) {
                HStack {
                    Text("Total Available Balance")
                        .font(VeyraTypography.subheadline)
                        .foregroundStyle(Color.white.opacity(0.75))
                    Spacer()
                    if let pct = snapshot.expenseChangePercent {
                        let isLower = pct <= 0
                        VeyraBadge(
                            "\(isLower ? "" : "+")\(String(format: "%.1f", pct))% vs last mo",
                            foreground: isLower ? VeyraColors.brandEmerald : VeyraColors.warningAmber,
                            background: Color.white.opacity(0.10)
                        )
                    }
                }

                Text(VeyraCurrencyFormatter.format(snapshot.totalAvailableBalance, currencyCode: viewModel.currencyCode))
                    .font(VeyraTypography.heroBalance)
                    .foregroundStyle(VeyraColors.brandPureWhite)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                HStack(spacing: VeyraSpacing.lg) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Income", systemImage: "arrow.down.left")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.brandEmerald)
                        Text(VeyraCurrencyFormatter.format(snapshot.monthlyIncome, currencyCode: viewModel.currencyCode))
                            .font(VeyraTypography.numericBody)
                            .foregroundStyle(VeyraColors.brandPureWhite)
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 2) {
                        Label("Expenses", systemImage: "arrow.up.right")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.expenseNegative)
                        Text(VeyraCurrencyFormatter.format(snapshot.monthlyExpenses, currencyCode: viewModel.currencyCode))
                            .font(VeyraTypography.numericBody)
                            .foregroundStyle(VeyraColors.brandPureWhite)
                    }
                }
            }
        }
    }

    private var quickActionsRow: some View {
        HStack(spacing: VeyraSpacing.sm) {
            quickActionButton(title: "Add Entry", icon: "plus") {
                coordinator.isQuickAddTransactionPresented = true
            }
            quickActionButton(title: "Budgets", icon: "chart.pie") {
                coordinator.selectedTab = .budgets
            }
            quickActionButton(title: "Analytics", icon: "chart.xyaxis.line") {
                coordinator.selectedTab = .analytics
            }
            quickActionButton(title: "Ledger", icon: "list.bullet") {
                coordinator.selectedTab = .transactions
            }
        }
    }

    private func quickActionButton(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button {
            HapticFeedback.impact(.light)
            action()
        } label: {
            VStack(spacing: VeyraSpacing.xxs + 2) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(VeyraColors.accentPrimary)
                    .frame(width: 40, height: 40)
                    .background(VeyraColors.accentPrimarySoft)
                    .clipShape(Circle())
                Text(title)
                    .font(VeyraTypography.captionBold)
                    .foregroundStyle(VeyraColors.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, VeyraSpacing.xs)
            .background(VeyraColors.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous)
                    .stroke(VeyraColors.borderHairline, lineWidth: 1)
            )
        }
    }

    private func metricsGrid(_ snapshot: DashboardSnapshot) -> some View {
        HStack(spacing: VeyraSpacing.sm) {
            VeyraCard {
                VStack(alignment: .leading, spacing: VeyraSpacing.xxs) {
                    Text("Total Savings")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.textSecondary)
                    Text(VeyraCurrencyFormatter.compact(snapshot.totalSavings, currencyCode: viewModel.currencyCode))
                        .font(VeyraTypography.numericTitle)
                        .foregroundStyle(VeyraColors.accentPrimary)
                    Text("Across active goals")
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.textTertiary)
                }
            }

            VeyraCard {
                VStack(alignment: .leading, spacing: VeyraSpacing.xxs) {
                    Text("Last Month Spend")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.textSecondary)
                    Text(VeyraCurrencyFormatter.compact(snapshot.previousMonthExpenses, currencyCode: viewModel.currencyCode))
                        .font(VeyraTypography.numericTitle)
                        .foregroundStyle(VeyraColors.textPrimary)
                    Text("Monthly benchmark")
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.textTertiary)
                }
            }
        }
    }

    private func budgetUtilizationCard(_ snapshot: DashboardSnapshot) -> some View {
        let pct = Int((snapshot.overallBudgetUtilization * 100).rounded())
        let tint: Color = snapshot.overallBudgetUtilization >= 1.0
            ? VeyraColors.expenseNegative
            : (snapshot.overallBudgetUtilization >= 0.8 ? VeyraColors.warningAmber : VeyraColors.accentPrimary)

        return VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.xs) {
                HStack {
                    Text("Budget Utilization")
                        .font(VeyraTypography.headline)
                        .foregroundStyle(VeyraColors.textPrimary)
                    Spacer()
                    Text("\(pct)%")
                        .font(VeyraTypography.numericBody)
                        .foregroundStyle(tint)
                }
                VeyraProgressBar(progress: snapshot.overallBudgetUtilization, tint: tint, height: 10)
                Text("Tracks monthly expenses against your active monthly budget limits.")
                    .font(VeyraTypography.caption)
                    .foregroundStyle(VeyraColors.textSecondary)
            }
        }
    }

    private func insightHighlightCard(_ insight: AIInsight) -> some View {
        VeyraCard(backgroundColor: VeyraColors.accentPrimarySoft, borderColor: VeyraColors.accentPrimary.opacity(0.35)) {
            VStack(alignment: .leading, spacing: VeyraSpacing.xs) {
                HStack {
                    Label("VEYRA AI Insight", systemImage: "sparkles")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.accentPrimary)
                    Spacer()
                    Button("See All") {
                        coordinator.selectedTab = .analytics
                    }
                    .font(VeyraTypography.captionBold)
                    .foregroundStyle(VeyraColors.accentPrimary)
                }
                Text(insight.title)
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                Text(insight.summary)
                    .font(VeyraTypography.callout)
                    .foregroundStyle(VeyraColors.textSecondary)
            }
        }
    }

    private func spendingBreakdownCard(_ snapshot: DashboardSnapshot) -> some View {
        let topCategories = Array(snapshot.categorySummary.prefix(5))
        return VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                Text("Spending Overview")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)

                Chart(topCategories) { item in
                    BarMark(
                        x: .value("Amount", NSDecimalNumber(decimal: item.amount).doubleValue),
                        y: .value("Category", item.category.name)
                    )
                    .foregroundStyle(Color(hex: item.category.hexColor))
                    .cornerRadius(6)
                }
                .frame(height: CGFloat(max(topCategories.count * 38, 120)))
                .chartXAxis(.hidden)

                ForEach(topCategories.prefix(3)) { item in
                    HStack {
                        Image(systemName: item.category.symbolName)
                            .foregroundStyle(Color(hex: item.category.hexColor))
                            .frame(width: 22)
                        Text(item.category.name)
                            .font(VeyraTypography.callout)
                            .foregroundStyle(VeyraColors.textPrimary)
                        Spacer()
                        Text(VeyraCurrencyFormatter.format(item.amount, currencyCode: viewModel.currencyCode))
                            .font(VeyraTypography.numericBody)
                            .foregroundStyle(VeyraColors.textPrimary)
                    }
                }
            }
        }
    }

    private func recentTransactionsSection(_ snapshot: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
            HStack {
                Text("Recent Transactions")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                Spacer()
                Button("View All") {
                    coordinator.selectedTab = .transactions
                }
                .font(VeyraTypography.captionBold)
                .foregroundStyle(VeyraColors.accentPrimary)
            }

            if snapshot.recentTransactions.isEmpty {
                VeyraEmptyStateView(
                    icon: "tray",
                    title: "No Transactions Yet",
                    message: "Record your first income or expense to bring your dashboard to life.",
                    actionTitle: "Add Transaction"
                ) {
                    coordinator.isQuickAddTransactionPresented = true
                }
            } else {
                VeyraCard(padding: VeyraSpacing.sm) {
                    VStack(spacing: 0) {
                        ForEach(Array(snapshot.recentTransactions.enumerated()), id: \.element.id) { idx, tx in
                            TransactionRowView(transaction: tx, currencyCode: viewModel.currencyCode)
                            if idx < snapshot.recentTransactions.count - 1 {
                                Divider().padding(.vertical, VeyraSpacing.xxs)
                            }
                        }
                    }
                }
            }
        }
    }
}
