//
//  AnalyticsViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

@MainActor
@Observable
public final class AnalyticsViewModel {
    public var timeframe: AnalyticsTimeframe = .monthly
    public var customStartDate: Date = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    public var customEndDate: Date = Date()
    public var report: AnalyticsReport?
    public var currencyCode: String = "INR"
    public var ownerName: String = "Ranjithkumar"
    public var allTransactions: [Transaction] = []
    public var exportedFileURL: URL?
    public var isLoading = false
    public var errorMessage: String?

    private let financeRepository: FinanceRepositoryProtocol
    private let analyticsUseCase = AnalyticsAndReportUseCase()

    public init(financeRepository: FinanceRepositoryProtocol) {
        self.financeRepository = financeRepository
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let profileTask = financeRepository.fetchUserProfile()
            async let txTask = financeRepository.fetchTransactions(filter: nil)
            let (profile, txs) = try await (profileTask, txTask)
            self.currencyCode = profile?.currencyCode ?? "INR"
            self.ownerName = profile?.fullName ?? "Ranjithkumar"
            self.allTransactions = txs
            self.report = analyticsUseCase.buildReport(
                transactions: txs,
                timeframe: timeframe,
                customStart: customStartDate,
                customEnd: customEndDate
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func exportCSVFile() -> URL? {
        let csv = analyticsUseCase.generateCSV(transactions: allTransactions, currencyCode: currencyCode)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEYRA_Report_\(VeyraDateFormatter.monthKey(for: Date())).csv")
        try? csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    public func exportPDFFile() -> URL? {
        guard let report else { return nil }
        let data = analyticsUseCase.generatePDFData(
            report: report,
            transactions: allTransactions,
            currencyCode: currencyCode,
            ownerName: ownerName
        )
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEYRA_Report_\(VeyraDateFormatter.monthKey(for: Date())).pdf")
        try? data.write(to: url, options: .atomic)
        return url
    }
}
