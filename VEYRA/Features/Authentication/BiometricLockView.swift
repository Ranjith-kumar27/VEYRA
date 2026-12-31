//
//  BiometricLockView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct BiometricLockView: View {
    private let biometricService: BiometricAuthenticating
    private let onUnlock: () async -> Bool
    private let onSignOut: () -> Void

    @State private var unlockFailed = false
    @State private var isAuthenticating = false

    public init(
        biometricService: BiometricAuthenticating,
        onUnlock: @escaping () async -> Bool,
        onSignOut: @escaping () -> Void
    ) {
        self.biometricService = biometricService
        self.onUnlock = onUnlock
        self.onSignOut = onSignOut
    }

    public var body: some View {
        ZStack {
            VeyraColors.brandMidnight.ignoresSafeArea()

            VStack(spacing: VeyraSpacing.xl) {
                Spacer()

                VeyraBrandMark(size: 84)

                VStack(spacing: VeyraSpacing.xs) {
                    Text("VEYRA Locked")
                        .font(VeyraTypography.titleMedium)
                        .foregroundStyle(VeyraColors.brandPureWhite)
                    Text("Authenticate with Face ID or device passcode to access your financial ledger.")
                        .font(VeyraTypography.callout)
                        .foregroundStyle(Color.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, VeyraSpacing.xl)

                if unlockFailed {
                    Text("Verification failed. Please try again.")
                        .font(VeyraTypography.caption)
                        .foregroundStyle(VeyraColors.expenseNegative)
                }

                Spacer()

                VStack(spacing: VeyraSpacing.sm) {
                    VeyraPrimaryButton(
                        biometricService.availability() == .touchID ? "Unlock with Touch ID" : "Unlock with Face ID",
                        icon: biometricService.availability() == .touchID ? "touchid" : "faceid",
                        isLoading: isAuthenticating
                    ) {
                        Task {
                            isAuthenticating = true
                            let success = await onUnlock()
                            isAuthenticating = false
                            unlockFailed = !success
                        }
                    }

                    Button("Sign Out Instead", action: onSignOut)
                        .font(VeyraTypography.subheadline)
                        .foregroundStyle(Color.white.opacity(0.75))
                        .padding(.top, VeyraSpacing.xs)
                }
                .padding(.horizontal, VeyraSpacing.lg)
                .padding(.bottom, VeyraSpacing.xl)
            }
        }
        .task {
            isAuthenticating = true
            let success = await onUnlock()
            isAuthenticating = false
            unlockFailed = !success
        }
    }
}
