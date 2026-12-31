//
//  AppEnvironment.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import SwiftData

@MainActor
public final class AppEnvironment: ObservableObject {
    public let configuration: AppConfiguration
    public let modelContainer: ModelContainer
    public let keychain: KeychainStoring
    public let biometricService: BiometricAuthenticating
    public let networkClient: NetworkClientProtocol
    public let notificationService: NotificationServicing
    public let financeRepository: FinanceRepositoryProtocol
    public let authRepository: AuthRepositoryProtocol
    public let aiInsightsRepository: AIInsightsRepositoryProtocol

    public init(inMemory: Bool = false) {
        let config = AppConfiguration.load()
        self.configuration = config

        let container: ModelContainer
        do {
            container = try VeyraModelContainerFactory.makeContainer(inMemory: inMemory)
        } catch {
            fatalError("Failed to initialize VEYRA SwiftData container: \(error.localizedDescription)")
        }
        self.modelContainer = container

        let keychainStore = KeychainStore()
        self.keychain = keychainStore
        self.biometricService = BiometricAuthService()

        let client = URLSessionNetworkClient(configuration: config, keychain: keychainStore)
        self.networkClient = client
        self.notificationService = NotificationService()

        let financeRepo = SwiftDataFinanceRepository(
            modelContainer: container,
            networkClient: client,
            configuration: config
        )
        self.financeRepository = financeRepo

        self.authRepository = AuthRepository(
            keychain: keychainStore,
            networkClient: client,
            configuration: config,
            financeRepository: financeRepo
        )

        self.aiInsightsRepository = AIInsightsRepository(
            modelContainer: container,
            networkClient: client,
            configuration: config
        )
    }

    public init(
        configuration: AppConfiguration,
        modelContainer: ModelContainer,
        keychain: KeychainStoring,
        biometricService: BiometricAuthenticating,
        networkClient: NetworkClientProtocol,
        notificationService: NotificationServicing,
        financeRepository: FinanceRepositoryProtocol,
        authRepository: AuthRepositoryProtocol,
        aiInsightsRepository: AIInsightsRepositoryProtocol
    ) {
        self.configuration = configuration
        self.modelContainer = modelContainer
        self.keychain = keychain
        self.biometricService = biometricService
        self.networkClient = networkClient
        self.notificationService = notificationService
        self.financeRepository = financeRepository
        self.authRepository = authRepository
        self.aiInsightsRepository = aiInsightsRepository
    }
}
