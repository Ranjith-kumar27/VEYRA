//
//  OnboardingView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

private struct OnboardingSlide: Identifiable {
    let id: Int
    let badge: String
    let title: String
    let subtitle: String
    let iconName: String
    let highlights: [String]
}

public struct OnboardingView: View {
    private let onComplete: () -> Void
    @State private var currentPage = 0

    private let slides: [OnboardingSlide] = [
        OnboardingSlide(
            id: 0,
            badge: "VEYRA",
            title: "Your Money.\nYour Future.",
            subtitle: "A calm, intelligent command center for cash flow, smart budgets, and long-term wealth discipline.",
            iconName: "chart.bar.xaxis",
            highlights: ["Real-time cash flow clarity", "Offline-first local persistence", "Instant multi-currency support"]
        ),
        OnboardingSlide(
            id: 1,
            badge: "SMART BUDGETING",
            title: "Spend With\nIntentional Precision.",
            subtitle: "Set monthly category limits, track utilization in real time, and catch overspending before it compounds.",
            iconName: "slider.horizontal.3",
            highlights: ["Category & overall monthly limits", "Early 80% threshold notifications", "Dedicated savings goal milestones"]
        ),
        OnboardingSlide(
            id: 2,
            badge: "PRIVATE AI INSIGHTS",
            title: "Guidance Grounded\nin Your Real Numbers.",
            subtitle: "Uncover spending spikes and savings opportunities with explicit consent, Face ID protection, and Keychain security.",
            iconName: "sparkles",
            highlights: ["Zero fabricated numbers", "Keychain & Face ID protection", "Export CSV & PDF reports anytime"]
        )
    ]

    public init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
    }

    public var body: some View {
        ZStack {
            VeyraColors.backgroundPrimary.ignoresSafeArea()

            VStack(spacing: VeyraSpacing.lg) {
                HStack {
                    HStack(spacing: VeyraSpacing.xs) {
                        VeyraBrandMark(size: 36, cornerRadius: 9)
                        Text("VEYRA")
                            .font(VeyraTypography.headline)
                            .tracking(1.6)
                            .foregroundStyle(VeyraColors.textPrimary)
                    }
                    Spacer()
                    if currentPage < slides.count - 1 {
                        Button("Skip") {
                            onComplete()
                        }
                        .font(VeyraTypography.subheadline)
                        .foregroundStyle(VeyraColors.textSecondary)
                        .accessibilityIdentifier("onboarding.skip")
                    }
                }
                .padding(.horizontal, VeyraSpacing.lg)
                .padding(.top, VeyraSpacing.sm)

                TabView(selection: $currentPage) {
                    ForEach(slides) { slide in
                        slideView(slide)
                            .tag(slide.id)
                            .padding(.horizontal, VeyraSpacing.lg)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Page indicators
                HStack(spacing: VeyraSpacing.xs) {
                    ForEach(slides) { slide in
                        Capsule()
                            .fill(slide.id == currentPage ? VeyraColors.brandEmerald : VeyraColors.borderHairline)
                            .frame(width: slide.id == currentPage ? 24 : 8, height: 8)
                            .animation(.easeInOut(duration: 0.2), value: currentPage)
                    }
                }

                VStack(spacing: VeyraSpacing.sm) {
                    if currentPage < slides.count - 1 {
                        VeyraPrimaryButton("Continue", icon: "arrow.right") {
                            withAnimation {
                                currentPage += 1
                            }
                        }
                        .accessibilityIdentifier("onboarding.continue")
                    } else {
                        VeyraPrimaryButton("Get Started", icon: "checkmark.shield.fill") {
                            onComplete()
                        }
                        .accessibilityIdentifier("onboarding.get_started")
                    }
                }
                .padding(.horizontal, VeyraSpacing.lg)
                .padding(.bottom, VeyraSpacing.lg)
            }
        }
    }

    private func slideView(_ slide: OnboardingSlide) -> some View {
        VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
            Spacer(minLength: VeyraSpacing.xs)

            VeyraCard(
                padding: VeyraSpacing.lg,
                backgroundColor: VeyraColors.heroCardBackground,
                borderColor: VeyraColors.heroCardBorder
            ) {
                VStack(alignment: .leading, spacing: VeyraSpacing.md) {
                    HStack {
                        VeyraBadge(
                            slide.badge,
                            foreground: VeyraColors.brandEmerald,
                            background: VeyraColors.brandEmerald.opacity(0.14)
                        )
                        Spacer()
                        Image(systemName: slide.iconName)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(VeyraColors.brandEmerald)
                    }

                    if slide.id == 0 {
                        HStack(spacing: VeyraSpacing.md) {
                            VeyraBrandMark(size: 64)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Personal Wealth Ledger")
                                    .font(VeyraTypography.headline)
                                    .foregroundStyle(VeyraColors.brandPureWhite)
                                Text("Built for global clarity")
                                    .font(VeyraTypography.caption)
                                    .foregroundStyle(Color.white.opacity(0.72))
                            }
                        }
                        .padding(.vertical, VeyraSpacing.xs)
                    }

                    Text(slide.title)
                        .font(VeyraTypography.titleLarge)
                        .foregroundStyle(VeyraColors.brandPureWhite)

                    Text(slide.subtitle)
                        .font(VeyraTypography.callout)
                        .foregroundStyle(Color.white.opacity(0.78))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                ForEach(slide.highlights, id: \.self) { point in
                    HStack(spacing: VeyraSpacing.sm) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(VeyraColors.accentPrimary)
                        Text(point)
                            .font(VeyraTypography.bodyMedium)
                            .foregroundStyle(VeyraColors.textPrimary)
                    }
                }
            }

            Spacer()
        }
    }
}
