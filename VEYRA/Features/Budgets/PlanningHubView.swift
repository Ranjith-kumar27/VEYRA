//
//  PlanningHubView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

private enum PlanningSection: String, CaseIterable, Identifiable {
    case budgets = "Smart Budgets"
    case goals = "Savings Goals"

    var id: String { rawValue }
}

public struct PlanningHubView: View {
    private let environment: AppEnvironment
    private let coordinator: AppCoordinator
    @State private var selectedSection: PlanningSection = .budgets

    public init(environment: AppEnvironment, coordinator: AppCoordinator) {
        self.environment = environment
        self.coordinator = coordinator
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Planning Section", selection: $selectedSection) {
                    ForEach(PlanningSection.allCases) { section in
                        Text(section.rawValue).tag(section)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, VeyraSpacing.md)
                .padding(.vertical, VeyraSpacing.xs)
                .background(VeyraColors.backgroundPrimary)

                switch selectedSection {
                case .budgets:
                    BudgetsView(financeRepository: environment.financeRepository)
                case .goals:
                    SavingsGoalsView(
                        financeRepository: environment.financeRepository,
                        notificationService: environment.notificationService
                    )
                }
            }
            .background(VeyraColors.backgroundPrimary)
            .navigationTitle("Plan")
        }
    }
}
