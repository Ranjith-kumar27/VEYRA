//
//  InsightsAndAnalyticsViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class InsightsAndAnalyticsViewController: UIViewController, UITableViewDataSource {
    @IBOutlet private weak var modeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var timeframeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var summaryCardView: UIView!
    @IBOutlet private weak var summaryLabel: UILabel!
    @IBOutlet private weak var chartView: VeyraBarChartView!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var exportCSVButton: UIButton!
    @IBOutlet private weak var exportPDFButton: UIButton!

    private var insights: [AIInsight] = []
    private var report: AnalyticsReport?
    private var allTransactions: [Transaction] = []
    private var currencyCode = "INR"
    private var ownerName = "Ranjithkumar"

    private var isAnalyticsMode: Bool { modeSegmentedControl.selectedSegmentIndex == 1 }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        VeyraUIStyle.styleCard(summaryCardView, isHero: true)
        VeyraUIStyle.styleSecondaryButton(exportCSVButton)
        VeyraUIStyle.stylePrimaryButton(exportPDFButton)
        tableView.dataSource = self
        tableView.backgroundColor = .clear
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadContent()
    }

    private func loadContent() {
        Task { @MainActor in
            let now = Date()
            let cal = Calendar.current
            let profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
            self.currencyCode = profile?.currencyCode ?? "INR"
            self.ownerName = profile?.fullName ?? "Ranjithkumar"

            let txs = (try? await AppServices.shared.financeRepository.fetchTransactions(filter: nil)) ?? []
            self.allTransactions = txs
            let budgets = (try? await AppServices.shared.financeRepository.fetchBudgets(
                month: cal.component(.month, from: now), year: cal.component(.year, from: now)
            )) ?? []
            let goals = (try? await AppServices.shared.financeRepository.fetchSavingsGoals()) ?? []

            let tf = AnalyticsTimeframe(rawValue: timeframeSegmentedControl.selectedSegmentIndex) ?? .monthly
            let builtReport = AnalyticsAndReportUseCase(calendar: cal).buildReport(transactions: txs, timeframe: tf, referenceDate: now)
            self.report = builtReport

            if let profile, profile.aiDataConsentGranted,
               let bundle = try? await AppServices.shared.aiInsightsRepository.generateInsights(
                   profile: profile, transactions: txs, budgets: budgets, goals: goals, referenceDate: now
               ) {
                self.insights = bundle.insights
                if !isAnalyticsMode {
                    summaryLabel.text = bundle.monthlySummary
                }
            } else {
                self.insights = []
                if !isAnalyticsMode {
                    summaryLabel.text = "Enable AI Insights consent in Settings to analyze your real spending and budgets."
                }
            }

            if isAnalyticsMode {
                summaryLabel.text = "Income: \(VeyraCurrencyFormatter.compact(builtReport.totalIncome, currencyCode: currencyCode)) • Expenses: \(VeyraCurrencyFormatter.compact(builtReport.totalExpenses, currencyCode: currencyCode)) • Savings Rate: \(String(format: "%.1f", builtReport.savingsRate))%"
            }

            chartView.data = builtReport.cashFlowSeries.prefix(7).map { point in
                BarChartDatum(
                    label: point.label,
                    value: NSDecimalNumber(decimal: point.expenses).doubleValue,
                    color: VeyraColors.brandEmerald
                )
            }
            timeframeSegmentedControl.isHidden = !isAnalyticsMode
            chartView.isHidden = !isAnalyticsMode
            tableView.reloadData()
        }
    }

    @IBAction private func modeChanged(_ sender: UISegmentedControl) {
        loadContent()
    }

    @IBAction private func timeframeChanged(_ sender: UISegmentedControl) {
        loadContent()
    }

    @IBAction private func didTapExportCSV(_ sender: UIButton) {
        let csv = AnalyticsAndReportUseCase().generateCSV(transactions: allTransactions, currencyCode: currencyCode)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEYRA_Report.csv")
        try? csv.write(to: url, atomically: true, encoding: .utf8)
        let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        present(share, animated: true)
    }

    @IBAction private func didTapExportPDF(_ sender: UIButton) {
        guard let report else { return }
        let pdfData = AnalyticsAndReportUseCase().generatePDFData(report: report, transactions: allTransactions, currencyCode: currencyCode, ownerName: ownerName)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("VEYRA_Report.pdf")
        try? pdfData.write(to: url, options: .atomic)
        let share = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        present(share, animated: true)
    }

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if isAnalyticsMode {
            return max(report?.categoryBreakdown.count ?? 0, 1)
        }
        return max(insights.count, 1)
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "InsightCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "InsightCell")
        cell.backgroundColor = VeyraColors.surfacePrimary
        cell.textLabel?.numberOfLines = 0
        cell.detailTextLabel?.numberOfLines = 0

        if isAnalyticsMode {
            guard let item = report?.categoryBreakdown[safe: indexPath.row] else {
                cell.textLabel?.text = "No expense categories in selected timeframe."
                cell.detailTextLabel?.text = nil
                return cell
            }
            cell.textLabel?.text = item.category.name
            cell.detailTextLabel?.text = "\(VeyraCurrencyFormatter.format(item.amount, currencyCode: currencyCode)) (\(String(format: "%.1f", item.percentage))%)"
            return cell
        } else {
            guard let insight = insights[safe: indexPath.row] else {
                cell.textLabel?.text = "No AI insights available yet."
                cell.detailTextLabel?.text = "Ensure AI consent is enabled in Settings and add transactions."
                return cell
            }
            cell.textLabel?.text = insight.title
            cell.detailTextLabel?.text = "\(insight.summary) \(insight.recommendation)"
            return cell
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
