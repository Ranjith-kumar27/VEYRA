//
//  AnalyticsView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Charts
import SwiftUI

public struct AnalyticsView: View {
    @State private var viewModel: AnalyticsViewModel

    public init(financeRepository: FinanceRepositoryProtocol) {
        _viewModel = State(initialValue: AnalyticsViewModel(financeRepository: financeRepository))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
                Picker("Timeframe", selection: $viewModel.timeframe) {
                    ForEach(AnalyticsTimeframe.allCases) { tf in
                        Text(tf.title).tag(tf)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: viewModel.timeframe) { _, _ in
                    Task { await viewModel.load() }
                }

                if viewModel.timeframe == .custom {
                    VeyraCard {
                        VStack(spacing: VeyraSpacing.sm) {
                            DatePicker("Start Date", selection: $viewModel.customStartDate, displayedComponents: .date)
                            DatePicker("End Date", selection: $viewModel.customEndDate, displayedComponents: .date)
                            VeyraSecondaryButton("Apply Date Range") {
                                Task { await viewModel.load() }
                            }
                        }
                    }
                }

                if let error = viewModel.errorMessage {
                    VeyraErrorBanner(message: error) {
                        Task { await viewModel.load() }
                    }
                }

                if viewModel.isLoading && viewModel.report == nil {
                    VeyraLoadingSkeleton()
                } else if let report = viewModel.report {
                    summaryKPIs(report)
                    incomeVsExpenseChart(report)
                    savingsTrendChart(report)
                    categoryPieSection(report)
                    exportSection
                }
            }
            .padding(VeyraSpacing.md)
        }
        .background(VeyraColors.backgroundPrimary)
        .task {
            await viewModel.load()
        }
    }

    private func summaryKPIs(_ report: AnalyticsReport) -> some View {
        HStack(spacing: VeyraSpacing.sm) {
            VeyraCard {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Income")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.textSecondary)
                    Text(VeyraCurrencyFormatter.compact(report.totalIncome, currencyCode: viewModel.currencyCode))
                        .font(VeyraTypography.numericBody)
                        .foregroundStyle(VeyraColors.incomePositive)
                }
            }
            VeyraCard {
                VeyraCardContent(
                    label: "Expenses",
                    value: VeyraCurrencyFormatter.compact(report.totalExpenses, currencyCode: viewModel.currencyCode),
                    color: VeyraColors.expenseNegative
                )
            }
            VeyraCard {
                VeyraCardContent(
                    label: "Saved",
                    value: "\(String(format: "%.0f", report.savingsRate))%",
                    color: VeyraColors.accentPrimary
                )
            }
        }
    }

    private func incomeVsExpenseChart(_ report: AnalyticsReport) -> some View {
        VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                Text("Income vs. Expenses")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)

                if report.cashFlowSeries.isEmpty {
                    Text("No data in selected period.")
                        .font(VeyraTypography.callout)
                        .foregroundStyle(VeyraColors.textSecondary)
                } else {
                    Chart(report.cashFlowSeries) { point in
                        BarMark(
                            x: .value("Period", point.label),
                            y: .value("Income", NSDecimalNumber(decimal: point.income).doubleValue)
                        )
                        .foregroundStyle(VeyraColors.incomePositive)
                        .position(by: .value("Type", "Income"))

                        BarMark(
                            x: .value("Period", point.label),
                            y: .value("Expenses", NSDecimalNumber(decimal: point.expenses).doubleValue)
                        )
                        .foregroundStyle(VeyraColors.expenseNegative)
                        .position(by: .value("Type", "Expenses"))
                    }
                    .frame(height: 200)
                }
            }
        }
    }

    private func savingsTrendChart(_ report: AnalyticsReport) -> some View {
        VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                Text("Net Savings Trend")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)

                Chart(report.cashFlowSeries) { point in
                    LineMark(
                        x: .value("Period", point.label),
                        y: .value("Net", NSDecimalNumber(decimal: point.netSavings).doubleValue)
                    )
                    .foregroundStyle(VeyraColors.accentPrimary)
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Period", point.label),
                        y: .value("Net", NSDecimalNumber(decimal: point.netSavings).doubleValue)
                    )
                    .foregroundStyle(VeyraColors.accentPrimary.opacity(0.14))
                    .interpolationMethod(.catmullRom)
                }
                .frame(height: 170)
            }
        }
    }

    private func categoryPieSection(_ report: AnalyticsReport) -> some View {
        VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                Text("Spending by Category")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)

                if report.categoryBreakdown.isEmpty {
                    Text("No expense records in this period.")
                        .font(VeyraTypography.callout)
                        .foregroundStyle(VeyraColors.textSecondary)
                } else {
                    Chart(report.categoryBreakdown) { item in
                        SectorMark(
                            angle: .value("Amount", NSDecimalNumber(decimal: item.amount).doubleValue),
                            innerRadius: .ratio(0.58),
                            angularInset: 2
                        )
                        .foregroundStyle(Color(hex: item.category.hexColor))
                    }
                    .frame(height: 190)

                    ForEach(report.categoryBreakdown) { item in
                        HStack {
                            Circle()
                                .fill(Color(hex: item.category.hexColor))
                                .frame(width: 10, height: 10)
                            Text(item.category.name)
                                .font(VeyraTypography.callout)
                            Spacer()
                            Text("\(String(format: "%.1f", item.percentage))%")
                                .font(VeyraTypography.caption)
                                .foregroundStyle(VeyraColors.textSecondary)
                            Text(VeyraCurrencyFormatter.format(item.amount, currencyCode: viewModel.currencyCode))
                                .font(VeyraTypography.numericBody)
                        }
                    }
                }
            }
        }
    }

    private var exportSection: some View {
        VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                Text("Financial Reports")
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                Text("Export your ledger and summary analytics as CSV or PDF.")
                    .font(VeyraTypography.caption)
                    .foregroundStyle(VeyraColors.textSecondary)

                HStack(spacing: VeyraSpacing.sm) {
                    if let csvURL = viewModel.exportCSVFile() {
                        ShareLink(item: csvURL) {
                            Label("Export CSV", systemImage: "tablecells")
                                .font(VeyraTypography.subheadline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(VeyraColors.surfaceSubtle)
                                .foregroundStyle(VeyraColors.textPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))
                        }
                    }

                    if let pdfURL = viewModel.exportPDFFile() {
                        ShareLink(item: pdfURL) {
                            Label("Export PDF", systemImage: "doc.richtext")
                                .font(VeyraTypography.subheadline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(VeyraColors.accentPrimarySoft)
                                .foregroundStyle(VeyraColors.accentPrimary)
                                .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))
                        }
                    }
                }
            }
        }
    }
}

private struct VeyraCardContent: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(VeyraTypography.captionBold)
                .foregroundStyle(VeyraColors.textSecondary)
            Text(value)
                .font(VeyraTypography.numericBody)
                .foregroundStyle(color)
        }
    }
}
