//
//  AuthenticationView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct AuthenticationView: View {
    @State private var viewModel: AuthenticationViewModel
    private let biometricService: BiometricAuthenticating
    private let onAuthenticated: (Bool) -> Void

    public init(
        authRepository: AuthRepositoryProtocol,
        biometricService: BiometricAuthenticating,
        onAuthenticated: @escaping (Bool) -> Void
    ) {
        _viewModel = State(initialValue: AuthenticationViewModel(authRepository: authRepository))
        self.biometricService = biometricService
        self.onAuthenticated = onAuthenticated
    }

    public var body: some View {
        ZStack {
            VeyraColors.backgroundPrimary.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: VeyraSpacing.lg) {
                    HStack(spacing: VeyraSpacing.sm) {
                        VeyraBrandMark(size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("VEYRA")
                                .font(VeyraTypography.titleMedium)
                                .foregroundStyle(VeyraColors.textPrimary)
                            Text("Your Money. Your Future.")
                                .font(VeyraTypography.caption)
                                .foregroundStyle(VeyraColors.accentPrimary)
                        }
                    }
                    .padding(.top, VeyraSpacing.md)

                    Picker("Authentication Mode", selection: $viewModel.mode) {
                        ForEach(AuthMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("auth.mode_picker")

                    if let error = viewModel.errorMessage {
                        VeyraErrorBanner(message: error)
                    }

                    if let info = viewModel.infoMessage {
                        VeyraCard(backgroundColor: VeyraColors.accentPrimarySoft, borderColor: VeyraColors.accentPrimary.opacity(0.4)) {
                            HStack(spacing: VeyraSpacing.xs) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(VeyraColors.accentPrimary)
                                Text(info)
                                    .font(VeyraTypography.caption)
                                    .foregroundStyle(VeyraColors.textPrimary)
                            }
                        }
                    }

                    VeyraCard {
                        VStack(spacing: VeyraSpacing.md) {
                            if viewModel.mode == .signUp {
                                VeyraTextField(
                                    label: "Full Name",
                                    placeholder: "Ranjithkumar",
                                    text: $viewModel.fullName,
                                    systemImage: "person"
                                )
                                .accessibilityIdentifier("auth.full_name")
                            }

                            VeyraTextField(
                                label: "Email Address",
                                placeholder: "name@example.com",
                                text: $viewModel.email,
                                systemImage: "envelope",
                                keyboardType: .emailAddress
                            )
                            .accessibilityIdentifier("auth.email")

                            VeyraTextField(
                                label: "Password",
                                placeholder: viewModel.mode == .signUp ? "Min 8 chars, letters & numbers" : "Enter your password",
                                text: $viewModel.password,
                                systemImage: "lock",
                                isSecure: true
                            )
                            .accessibilityIdentifier("auth.password")

                            if viewModel.mode == .signIn {
                                HStack {
                                    Spacer()
                                    Button("Forgot Password?") {
                                        viewModel.resetEmail = viewModel.email
                                        viewModel.isForgotPasswordPresented = true
                                    }
                                    .font(VeyraTypography.captionBold)
                                    .foregroundStyle(VeyraColors.accentPrimary)
                                }
                            }

                            VeyraPrimaryButton(
                                viewModel.mode == .signIn ? "Sign In" : "Create Account",
                                icon: viewModel.mode == .signIn ? "arrow.right.circle.fill" : "person.badge.plus",
                                isLoading: viewModel.isLoading,
                                isDisabled: !viewModel.isFormValid
                            ) {
                                Task {
                                    await viewModel.submit(onAuthenticated: onAuthenticated)
                                }
                            }
                            .accessibilityIdentifier("auth.submit")
                        }
                    }

                    HStack(spacing: VeyraSpacing.xs) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(VeyraColors.accentPrimary)
                        Text("Credentials are protected in the iOS Keychain and never logged.")
                            .font(VeyraTypography.caption)
                            .foregroundStyle(VeyraColors.textSecondary)
                    }
                    .padding(.horizontal, VeyraSpacing.xxs)
                }
                .padding(VeyraSpacing.lg)
            }
        }
        .sheet(isPresented: $viewModel.isForgotPasswordPresented) {
            NavigationStack {
                VStack(spacing: VeyraSpacing.lg) {
                    Text("Enter your account email and VEYRA will send password recovery instructions.")
                        .font(VeyraTypography.callout)
                        .foregroundStyle(VeyraColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    VeyraTextField(
                        label: "Email Address",
                        placeholder: "name@example.com",
                        text: $viewModel.resetEmail,
                        systemImage: "envelope",
                        keyboardType: .emailAddress
                    )

                    VeyraPrimaryButton("Send Recovery Link", isLoading: viewModel.isLoading) {
                        Task { await viewModel.sendPasswordReset() }
                    }
                    Spacer()
                }
                .padding(VeyraSpacing.lg)
                .background(VeyraColors.backgroundPrimary)
                .navigationTitle("Reset Password")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            viewModel.isForgotPasswordPresented = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
