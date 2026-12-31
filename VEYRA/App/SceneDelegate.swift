//
//  SceneDelegate.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftData
import UIKit

@MainActor
public final class AppServices {
    public static let shared = AppServices()

    public let configuration: AppConfiguration
    public let modelContainer: ModelContainer
    public let keychain: KeychainStoring
    public let biometricService: BiometricAuthenticating
    public let networkClient: NetworkClientProtocol
    public let notificationService: NotificationServicing
    public let financeRepository: FinanceRepositoryProtocol
    public let authRepository: AuthRepositoryProtocol
    public let aiInsightsRepository: AIInsightsRepositoryProtocol

    private init() {
        let config = AppConfiguration.load()
        self.configuration = config
        do {
            self.modelContainer = try VeyraModelContainerFactory.makeContainer(inMemory: false)
        } catch {
            self.modelContainer = (try? VeyraModelContainerFactory.makeContainer(inMemory: true))
                ?? { fatalError("Unable to create ModelContainer: \(error)") }()
        }

        let keychainStore = KeychainStore()
        self.keychain = keychainStore
        self.biometricService = BiometricAuthService()
        let client = URLSessionNetworkClient(configuration: config, keychain: keychainStore)
        self.networkClient = client
        self.notificationService = NotificationService()

        let financeRepo = SwiftDataFinanceRepository(modelContainer: modelContainer, networkClient: client, configuration: config)
        self.financeRepository = financeRepo
        self.authRepository = AuthRepository(keychain: keychainStore, networkClient: client, configuration: config, financeRepository: financeRepo)
        self.aiInsightsRepository = AIInsightsRepository(modelContainer: modelContainer, networkClient: client, configuration: config)
    }
}

public final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    public var window: UIWindow?
    private let onboardingKey = "veyra.has_completed_onboarding"

    public func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.tintColor = VeyraColors.accentPrimary
        self.window = window
        window.makeKeyAndVisible()

        Task { @MainActor in
            await routeInitialScreen()
        }
    }

    public func sceneDidEnterBackground(_ scene: UIScene) {
        Task { @MainActor in
            let profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
            if profile?.biometricLockEnabled == true,
               let root = window?.rootViewController as? UITabBarController,
               root.restorationIdentifier != "BiometricLockVC" {
                showStoryboardScreen(identifier: "BiometricLockVC")
            }
        }
    }

    @MainActor
    public func routeInitialScreen() async {
        try? await AppServices.shared.financeRepository.seedDefaultCategoriesIfNeeded()
        let profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
        applyAppearance(profile?.appearancePreference ?? .system)

        let hasOnboarded = UserDefaults.standard.bool(forKey: onboardingKey)
        if !hasOnboarded && profile == nil {
            showStoryboardScreen(identifier: "OnboardingVC")
            return
        }

        guard let _ = await AppServices.shared.authRepository.currentSession() else {
            showStoryboardScreen(identifier: "AuthVC")
            return
        }

        if let profile {
            if profile.monthlyIncomeTarget <= 0 && profile.fullName.isEmpty {
                showStoryboardScreen(identifier: "ProfileSetupVC")
            } else if profile.biometricLockEnabled {
                showStoryboardScreen(identifier: "BiometricLockVC")
            } else {
                showStoryboardScreen(identifier: "MainTabBarController")
            }
        } else {
            showStoryboardScreen(identifier: "ProfileSetupVC")
        }
    }

    @MainActor
    public func applyAppearance(_ preference: AppearancePreference) {
        window?.overrideUserInterfaceStyle = preference.userInterfaceStyle
    }

    @MainActor
    public func markOnboardingComplete() {
        UserDefaults.standard.set(true, forKey: onboardingKey)
        showStoryboardScreen(identifier: "AuthVC")
    }

    @MainActor
    public func showStoryboardScreen(identifier: String) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let controller = storyboard.instantiateViewController(withIdentifier: identifier)
        guard let window else { return }
        window.rootViewController = controller
        UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve, animations: nil)
    }

    @MainActor
    public func handleAccountDeleted() {
        UserDefaults.standard.removeObject(forKey: onboardingKey)
        applyAppearance(.system)
        showStoryboardScreen(identifier: "OnboardingVC")
    }

    public static var current: SceneDelegate? {
        UIApplication.shared.connectedScenes
            .compactMap { $0.delegate as? SceneDelegate }
            .first
    }
}
