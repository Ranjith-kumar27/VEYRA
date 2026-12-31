//
//  VEYRAApp.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftData
import SwiftUI

@main
public struct VEYRAApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var environment: AppEnvironment
    @State private var coordinator: AppCoordinator

    public init() {
        let env = AppEnvironment()
        _environment = State(initialValue: env)
        _coordinator = State(initialValue: AppCoordinator(environment: env))
    }

    public var body: some Scene {
        WindowGroup {
            RootContainerView(environment: environment, coordinator: coordinator)
                .preferredColorScheme(coordinator.appearancePreference.colorScheme)
                .task {
                    await coordinator.bootstrap()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .background {
                        coordinator.lockIfEnabled()
                    }
                }
        }
        .modelContainer(environment.modelContainer)
    }
}

private struct RootContainerView: View {
    let environment: AppEnvironment
    @Bindable var coordinator: AppCoordinator

    var body: some View {
        Group {
            switch coordinator.flowState {
            case .launching:
                LaunchSplashView()
            case .onboarding:
                OnboardingView {
                    coordinator.completeOnboarding()
                }
            case .authentication:
                AuthenticationView(
                    authRepository: environment.authRepository,
                    biometricService: environment.biometricService,
                    onAuthenticated: { isNewAccount in
                        Task {
                            await coordinator.handleAuthenticated(needsProfileSetup: isNewAccount)
                        }
                    }
                )
            case .profileSetup:
                ProfileSetupView(
                    financeRepository: environment.financeRepository,
                    existingProfile: coordinator.userProfile,
                    onCompleted: { updatedProfile in
                        Task {
                            await coordinator.completeProfileSetup(updatedProfile)
                        }
                    }
                )
            case .biometricLock:
                BiometricLockView(
                    biometricService: environment.biometricService,
                    onUnlock: {
                        await coordinator.unlockWithBiometrics()
                    },
                    onSignOut: {
                        Task { await coordinator.signOut() }
                    }
                )
            case .main:
                MainTabShellView(environment: environment, coordinator: coordinator)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: coordinator.flowState)
    }
}

private struct LaunchSplashView: View {
    var body: some View {
        ZStack {
            VeyraColors.brandMidnight.ignoresSafeArea()
            VStack(spacing: VeyraSpacing.md) {
                VeyraBrandMark(size: 88)
                Text("VEYRA")
                    .font(VeyraTypography.titleLarge)
                    .tracking(3)
                    .foregroundStyle(VeyraColors.brandPureWhite)
                Text("Your Money. Your Future.")
                    .font(VeyraTypography.callout)
                    .foregroundStyle(VeyraColors.brandEmerald)
            }
        }
    }
}
