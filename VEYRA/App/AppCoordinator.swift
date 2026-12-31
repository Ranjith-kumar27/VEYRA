//
//  AppCoordinator.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import SwiftUI

public enum AppFlowState: Equatable {
    case launching
    case onboarding
    case authentication
    case profileSetup
    case biometricLock
    case main
}

public enum MainTab: String, CaseIterable, Identifiable {
    case dashboard
    case transactions
    case budgets
    case analytics
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dashboard: return "Home"
        case .transactions: return "Ledger"
        case .budgets: return "Plan"
        case .analytics: return "Insights"
        case .settings: return "Settings"
        }
    }

    public var symbolName: String {
        switch self {
        case .dashboard: return "house.fill"
        case .transactions: return "list.bullet.rectangle.portrait"
        case .budgets: return "chart.pie.fill"
        case .analytics: return "sparkles"
        case .settings: return "gearshape.fill"
        }
    }
}

@MainActor
@Observable
public final class AppCoordinator {
    public var flowState: AppFlowState = .launching
    public var selectedTab: MainTab = .dashboard
    public var userProfile: UserProfile?
    public var appearancePreference: AppearancePreference = .system
    public var isQuickAddTransactionPresented = false

    private let environment: AppEnvironment
    private let defaults: UserDefaults
    private let onboardingKey = "veyra.has_completed_onboarding"

    public init(environment: AppEnvironment, defaults: UserDefaults = .standard) {
        self.environment = environment
        self.defaults = defaults
    }

    public func bootstrap() async {
        try? await environment.financeRepository.seedDefaultCategoriesIfNeeded()
        let profile = try? await environment.financeRepository.fetchUserProfile()
        self.userProfile = profile
        if let profile {
            self.appearancePreference = profile.appearancePreference
        }

        let hasOnboarded = defaults.bool(forKey: onboardingKey)
        if !hasOnboarded && profile == nil {
            flowState = .onboarding
            return
        }

        guard let _ = await environment.authRepository.currentSession() else {
            flowState = .authentication
            return
        }

        if let profile {
            if profile.monthlyIncomeTarget <= 0 && profile.fullName.isEmpty {
                flowState = .profileSetup
            } else if profile.biometricLockEnabled {
                flowState = .biometricLock
            } else {
                flowState = .main
            }
        } else {
            flowState = .profileSetup
        }
    }

    public func completeOnboarding() {
        defaults.set(true, forKey: onboardingKey)
        flowState = .authentication
    }

    public func handleAuthenticated(needsProfileSetup: Bool) async {
        defaults.set(true, forKey: onboardingKey)
        let profile = try? await environment.financeRepository.fetchUserProfile()
        self.userProfile = profile
        if let profile {
            self.appearancePreference = profile.appearancePreference
        }
        flowState = needsProfileSetup ? .profileSetup : .main
    }

    public func completeProfileSetup(_ profile: UserProfile) async {
        self.userProfile = profile
        self.appearancePreference = profile.appearancePreference
        flowState = .main
    }

    public func unlockWithBiometrics() async -> Bool {
        let success = await environment.biometricService.authenticate(reason: "Unlock VEYRA")
        if success {
            flowState = .main
        }
        return success
    }

    public func lockIfEnabled() {
        if userProfile?.biometricLockEnabled == true && flowState == .main {
            flowState = .biometricLock
        }
    }

    public func updateAppearance(_ preference: AppearancePreference) async {
        appearancePreference = preference
        if var profile = userProfile {
            profile.appearancePreference = preference
            userProfile = profile
            try? await environment.financeRepository.saveUserProfile(profile)
        }
    }

    public func reloadProfile() async {
        if let profile = try? await environment.financeRepository.fetchUserProfile() {
            self.userProfile = profile
            self.appearancePreference = profile.appearancePreference
        }
    }

    public func signOut() async {
        try? await environment.authRepository.logout()
        flowState = .authentication
    }

    public func handleAccountDeleted() {
        defaults.removeObject(forKey: onboardingKey)
        userProfile = nil
        appearancePreference = .system
        flowState = .onboarding
    }
}
