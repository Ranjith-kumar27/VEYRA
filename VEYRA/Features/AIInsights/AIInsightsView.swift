//
//  AIInsightsView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct AIInsightsView: View {
    @State private var viewModel: AIInsightsViewModel

    public init(
        financeRepository: FinanceRepositoryProtocol,
        aiInsightsRepository: AIInsightsRepositoryProtocol
    ) {
        _viewModel = State(
            initialValue: AIInsightsViewModel(
                financeRepository: financeRepository,
                aiInsightsRepository: aiInsightsRepository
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

                if viewModel.isLoading && viewModel.bundle == nil {
                    VeyraLoadingSkeleton()
                } else if !viewModel.hasConsent {
                    consentRequiredCard
                } else if let bundle = viewModel.bundle {
                    summaryCard(bundle)

                    HStack {
                        Text("Personalized Findings")
                            .font(VeyraTypography.headline)
                            .foregroundStyle(VeyraColors.textPrimary)
                        Spacer()
                        Button {
                            Task { await viewModel.load() }
                        } label: {
                            Label("Refresh", systemImage: "arrow.clockwise")
                                .font(VeyraTypography.captionBold)
                                .foregroundStyle(VeyraColors.accentPrimary)
                        }
                    }

                    if bundle.insights.isEmpty {
                        VeyraEmptyStateView(
                            icon: "sparkles",
                            title: "All Caught Up",
                            message: "No new alerts right now. Refresh anytime after adding new transactions."
                        )
                    } else {
                        ForEach(bundle.insights) { insight in
                            insightCard(insight)
                        }
                    }

                    Text("Insights are computed strictly from your recorded VEYRA ledger. VEYRA never fabricates financial figures or guarantees investment returns.")
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.textTertiary)
                        .padding(.top, VeyraSpacing.xs)
                }
            }
            .padding(VeyraSpacing.md)
        }
        .background(VeyraColors.backgroundPrimary)
        .task {
            await viewModel.load()
        }
    }

    private var consentRequiredCard: some View {
        VeyraCard(padding: VeyraSpacing.lg) {
            VStack(alignment: .leading, spacing: VeyraSpacing.md) {
                HStack {
                    Image(systemName: "hand.raised.fill")
                        .font(.title2)
                        .foregroundStyle(VeyraColors.accentPrimary)
                    Text("Consent Required for AI Insights")
                        .font(VeyraTypography.headline)
                        .foregroundStyle(VeyraColors.textPrimary)
                }
                Text("VEYRA only analyzes your actual transactions, budgets, and savings goals with your explicit permission. You can revoke consent anytime in Settings.")
                    .font(VeyraTypography.callout)
                    .foregroundStyle(VeyraColors.textSecondary)

                VeyraPrimaryButton("Enable AI Financial Insights", icon: "sparkles") {
                    Task { await viewModel.grantConsentAndAnalyze() }
                }
            }
        }
    }

    private func summaryCard(_ bundle: AIInsightsBundle) -> some View {
        VeyraCard(
            padding: VeyraSpacing.lg,
            backgroundColor: VeyraColors.heroCardBackground,
            borderColor: VeyraColors.heroCardBorder
        ) {
            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                HStack {
                    Label("Monthly AI Summary", systemImage: "sparkles")
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(VeyraColors.brandEmerald)
                    Spacer()
                    VeyraBadge(
                        bundle.sourceDescription,
                        foreground: VeyraColors.brandPureWhite,
                        background: Color.white.opacity(0.12)
                    )
                }
                Text(bundle.monthlySummary)
                    .font(VeyraTypography.bodyMedium)
                    .foregroundStyle(VeyraColors.brandPureWhite)
            }
        }
    }

    private func insightCard(_ insight: AIInsight) -> some View {
        let accent: Color
        let icon: String
        switch insight.severity {
        case .positive:
            accent = VeyraColors.incomePositive
            icon = "arrow.up.right.circle.fill"
        case .advisory:
            accent = VeyraColors.infoSteel
            icon = "lightbulb.fill"
        case .warning:
            accent = VeyraColors.warningAmber
            icon = "exclamationmark.triangle.fill"
        }

        return VeyraCard {
            VStack(alignment: .leading, spacing: VeyraSpacing.xs) {
                HStack {
                    Label(insight.categoryTag, systemImage: icon)
                        .font(VeyraTypography.captionBold)
                        .foregroundStyle(accent)
                    Spacer()
                    Button {
                        Task { await viewModel.dismissInsight(id: insight.id) }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption)
                            .foregroundStyle(VeyraColors.textTertiary)
                    }
                    .accessibilityLabel("Dismiss insight")
                }

                Text(insight.title)
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)

                Text(insight.summary)
                    .font(VeyraTypography.callout)
                    .foregroundStyle(VeyraColors.textSecondary)

                Divider().padding(.vertical, VeyraSpacing.xxs)

                HStack(alignment: .top, spacing: VeyraSpacing.xs) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundStyle(VeyraColors.accentPrimary)
                    Text(insight.recommendation)
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.textPrimary)
                }
            }
        }
    }
}
