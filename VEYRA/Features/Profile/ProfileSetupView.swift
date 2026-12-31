//
//  ProfileSetupView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct ProfileSetupView: View {
    private let financeRepository: FinanceRepositoryProtocol
    private let existingProfile: UserProfile?
    private let onCompleted: (UserProfile) -> Void

    @State private var fullName: String
    @State private var selectedCountry: CountryOption
    @State private var selectedCurrency: CurrencyOption
    @State private var monthlyIncomeText: String
    @State private var savingsTargetPercentage: Double
    @State private var aiConsentGranted: Bool
    @State private var loadSamplePortfolio = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    public init(
        financeRepository: FinanceRepositoryProtocol,
        existingProfile: UserProfile?,
        onCompleted: @escaping (UserProfile) -> Void
    ) {
        self.financeRepository = financeRepository
        self.existingProfile = existingProfile
        self.onCompleted = onCompleted

        _fullName = State(initialValue: existingProfile?.fullName ?? "Ranjithkumar")
        let initialCountry = CountryOption.supported.first { $0.code == existingProfile?.countryCode } ?? CountryOption.supported[0]
        let initialCurrency = CurrencyOption.supported.first { $0.code == existingProfile?.currencyCode } ?? CurrencyOption.supported[0]
        _selectedCountry = State(initialValue: initialCountry)
        _selectedCurrency = State(initialValue: initialCurrency)
        let incomeVal = existingProfile?.monthlyIncomeTarget ?? 0
        _monthlyIncomeText = State(initialValue: incomeVal > 0 ? NSDecimalNumber(decimal: incomeVal).stringValue : "")
        _savingsTargetPercentage = State(initialValue: existingProfile?.savingsTargetPercentage ?? 20)
        _aiConsentGranted = State(initialValue: existingProfile?.aiDataConsentGranted ?? true)
    }

    public var body: some View {
        NavigationStack {
            ZStack {
                VeyraColors.backgroundPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
                        VStack(alignment: .leading, spacing: VeyraSpacing.xxs) {
                            Text("Personalize VEYRA")
                                .font(VeyraTypography.titleMedium)
                                .foregroundStyle(VeyraColors.textPrimary)
                            Text("Configure your base currency, monthly income baseline, and financial preferences.")
                                .font(VeyraTypography.callout)
                                .foregroundStyle(VeyraColors.textSecondary)
                        }

                        if let errorMessage {
                            VeyraErrorBanner(message: errorMessage)
                        }

                        VeyraCard {
                            VStack(spacing: VeyraSpacing.md) {
                                VeyraTextField(
                                    label: "Display Name",
                                    placeholder: "Ranjithkumar",
                                    text: $fullName,
                                    systemImage: "person.fill"
                                )

                                HStack {
                                    Text("Country")
                                        .font(VeyraTypography.bodyMedium)
                                    Spacer()
                                    Picker("Country", selection: $selectedCountry) {
                                        ForEach(CountryOption.supported) { country in
                                            Text(country.name).tag(country)
                                        }
                                    }
                                    .onChange(of: selectedCountry) { _, newCountry in
                                        if let match = CurrencyOption.supported.first(where: { $0.code == newCountry.defaultCurrency }) {
                                            selectedCurrency = match
                                        }
                                    }
                                }

                                Divider()

                                HStack {
                                    Text("Currency")
                                        .font(VeyraTypography.bodyMedium)
                                    Spacer()
                                    Picker("Currency", selection: $selectedCurrency) {
                                        ForEach(CurrencyOption.supported) { currency in
                                            Text("\(currency.code) (\(currency.symbol))").tag(currency)
                                        }
                                    }
                                }

                                VeyraTextField(
                                    label: "Monthly Income Baseline (\(selectedCurrency.symbol))",
                                    placeholder: "120000",
                                    text: $monthlyIncomeText,
                                    systemImage: "banknote",
                                    keyboardType: .decimalPad
                                )

                                VStack(alignment: .leading, spacing: VeyraSpacing.xs) {
                                    HStack {
                                        Text("Target Savings Rate")
                                            .font(VeyraTypography.captionBold)
                                            .foregroundStyle(VeyraColors.textSecondary)
                                        Spacer()
                                        Text("\(Int(savingsTargetPercentage))%")
                                            .font(VeyraTypography.numericBody)
                                            .foregroundStyle(VeyraColors.accentPrimary)
                                    }
                                    Slider(value: $savingsTargetPercentage, in: 5...60, step: 5)
                                        .tint(VeyraColors.accentPrimary)
                                }
                            }
                        }

                        VeyraCard {
                            VStack(alignment: .leading, spacing: VeyraSpacing.sm) {
                                Toggle(isOn: $aiConsentGranted) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("AI Financial Insights")
                                            .font(VeyraTypography.headline)
                                        Text("Allow VEYRA to analyze your real transactions and budgets to suggest savings opportunities.")
                                            .font(VeyraTypography.caption)
                                            .foregroundStyle(VeyraColors.textSecondary)
                                    }
                                }
                                .tint(VeyraColors.accentPrimary)

                                Divider()

                                Toggle(isOn: $loadSamplePortfolio) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Preload Sample Portfolio")
                                            .font(VeyraTypography.headline)
                                        Text("Add realistic sample transactions, budgets, and a savings goal for instant exploration.")
                                            .font(VeyraTypography.caption)
                                            .foregroundStyle(VeyraColors.textSecondary)
                                    }
                                }
                                .tint(VeyraColors.accentPrimary)
                            }
                        }

                        VeyraPrimaryButton("Finish Setup", icon: "checkmark", isLoading: isSaving) {
                            Task { await saveProfile() }
                        }
                    }
                    .padding(VeyraSpacing.lg)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func saveProfile() async {
        let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter your display name."
            return
        }

        let income = InputValidator.parsePositiveAmount(monthlyIncomeText) ?? 0

        isSaving = true
        defer { isSaving = false }

        var profile = existingProfile ?? UserProfile(email: "", fullName: trimmedName)
        profile.fullName = trimmedName
        profile.countryCode = selectedCountry.code
        profile.currencyCode = selectedCurrency.code
        profile.monthlyIncomeTarget = income
        profile.savingsTargetPercentage = savingsTargetPercentage
        profile.aiDataConsentGranted = aiConsentGranted
        profile.updatedAt = Date()

        do {
            try await financeRepository.saveUserProfile(profile)
            if loadSamplePortfolio {
                try await PreviewDataSeeder.seedDemoPortfolio(into: financeRepository, profile: profile)
            }
            HapticFeedback.notify(.success)
            onCompleted(profile)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
