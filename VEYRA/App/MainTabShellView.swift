//
//  MainTabShellView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

public struct MainTabShellView: View {
    public let environment: AppEnvironment
    @Bindable public var coordinator: AppCoordinator

    public init(environment: AppEnvironment, coordinator: AppCoordinator) {
        self.environment = environment
        self.coordinator = coordinator
    }

    public var body: some View {
        TabView(selection: $coordinator.selectedTab) {
            DashboardView(environment: environment, coordinator: coordinator)
                .tabItem {
                    Label(MainTab.dashboard.title, systemImage: MainTab.dashboard.symbolName)
                }
                .tag(MainTab.dashboard)

            TransactionsView(environment: environment, coordinator: coordinator)
                .tabItem {
                    Label(MainTab.transactions.title, systemImage: MainTab.transactions.symbolName)
                }
                .tag(MainTab.transactions)

            PlanningHubView(environment: environment, coordinator: coordinator)
                .tabItem {
                    Label(MainTab.budgets.title, systemImage: MainTab.budgets.symbolName)
                }
                .tag(MainTab.budgets)

            IntelligenceHubView(environment: environment, coordinator: coordinator)
                .tabItem {
                    Label(MainTab.analytics.title, systemImage: MainTab.analytics.symbolName)
                }
                .tag(MainTab.analytics)

            SettingsView(environment: environment, coordinator: coordinator)
                .tabItem {
                    Label(MainTab.settings.title, systemImage: MainTab.settings.symbolName)
                }
                .tag(MainTab.settings)
        }
        .tint(VeyraColors.accentPrimary)
        .sheet(isPresented: $coordinator.isQuickAddTransactionPresented) {
            TransactionEditorView(
                financeRepository: environment.financeRepository,
                notificationService: environment.notificationService,
                currencyCode: coordinator.userProfile?.currencyCode ?? "INR",
                existingTransaction: nil,
                onSaved: {
                    Task { await coordinator.reloadProfile() }
                }
            )
        }
    }
}
