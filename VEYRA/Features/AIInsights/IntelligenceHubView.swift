//
//  IntelligenceHubView.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

private enum IntelligenceSection: String, CaseIterable, Identifiable {
    case aiInsights = "AI Insights"
    case analytics = "Analytics & Reports"

    var id: String { rawValue }
}

public struct IntelligenceHubView: View {
    private let environment: AppEnvironment
    private let coordinator: AppCoordinator
    @State private var selectedSection: IntelligenceSection = .aiInsights

    public init(environment: AppEnvironment, coordinator: AppCoordinator) {
        self.environment = environment
        self.coordinator = coordinator
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Intelligence Mode", selection: $selectedSection) {
                    ForEach(IntelligenceSection.allCases) { section in
                        Text(section.rawValue).tag(section)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, VeyraSpacing.md)
                .padding(.vertical, VeyraSpacing.xs)
                .background(VeyraColors.backgroundPrimary)

                switch selectedSection {
                case .aiInsights:
                    AIInsightsView(
                        financeRepository: environment.financeRepository,
                        aiInsightsRepository: environment.aiInsightsRepository
                    )
                case .analytics:
                    AnalyticsView(financeRepository: environment.financeRepository)
                }
            }
            .background(VeyraColors.backgroundPrimary)
            .navigationTitle("Insights")
        }
    }
}
