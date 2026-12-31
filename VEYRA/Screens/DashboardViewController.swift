//
//  DashboardViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class DashboardViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    @IBOutlet private weak var logoImageView: UIImageView!
    @IBOutlet private weak var greetingLabel: UILabel!
    @IBOutlet private weak var heroCardView: UIView!
    @IBOutlet private weak var balanceLabel: UILabel!
    @IBOutlet private weak var incomeLabel: UILabel!
    @IBOutlet private weak var expensesLabel: UILabel!
    @IBOutlet private weak var savingsLabel: UILabel!
    @IBOutlet private weak var budgetPercentLabel: UILabel!
    @IBOutlet private weak var budgetProgressView: UIProgressView!
    @IBOutlet private weak var chartContainerView: UIView!
    @IBOutlet private weak var chartView: VeyraBarChartView!
    @IBOutlet private weak var insightCardView: UIView!
    @IBOutlet private weak var insightLabel: UILabel!
    @IBOutlet private weak var recentTableView: UITableView!

    private var recentTransactions: [Transaction] = []
    private var currencyCode = "INR"

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        logoImageView.layer.cornerRadius = 9
        logoImageView.clipsToBounds = true
        VeyraUIStyle.styleCard(heroCardView, isHero: true)
        VeyraUIStyle.styleCard(chartContainerView)
        VeyraUIStyle.styleCard(insightCardView)
        insightCardView.backgroundColor = VeyraColors.accentPrimarySoft
        recentTableView.dataSource = self
        recentTableView.delegate = self
        recentTableView.backgroundColor = .clear
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadDashboard()
    }

    private func loadDashboard() {
        Task { @MainActor in
            let now = Date()
            let cal = Calendar.current
            let month = cal.component(.month, from: now)
            let year = cal.component(.year, from: now)

            let profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
            let transactions = (try? await AppServices.shared.financeRepository.fetchTransactions(filter: nil)) ?? []
            let budgets = (try? await AppServices.shared.financeRepository.fetchBudgets(month: month, year: year)) ?? []
            let goals = (try? await AppServices.shared.financeRepository.fetchSavingsGoals()) ?? []

            self.currencyCode = profile?.currencyCode ?? "INR"
            let name = profile?.fullName ?? "Ranjithkumar"
            greetingLabel.text = "Welcome back, \(name)"

            let snapshot = DashboardSummaryUseCase(calendar: cal).computeSnapshot(
                transactions: transactions,
                budgets: budgets,
                goals: goals,
                referenceDate: now
            )

            balanceLabel.text = VeyraCurrencyFormatter.format(snapshot.totalAvailableBalance, currencyCode: currencyCode)
            incomeLabel.text = VeyraCurrencyFormatter.compact(snapshot.monthlyIncome, currencyCode: currencyCode)
            expensesLabel.text = VeyraCurrencyFormatter.compact(snapshot.monthlyExpenses, currencyCode: currencyCode)
            savingsLabel.text = VeyraCurrencyFormatter.compact(snapshot.totalSavings, currencyCode: currencyCode)

            let pct = Int((snapshot.overallBudgetUtilization * 100).rounded())
            budgetPercentLabel.text = "\(pct)% used"
            budgetProgressView.progress = Float(min(max(snapshot.overallBudgetUtilization, 0), 1))
            budgetProgressView.progressTintColor = snapshot.overallBudgetUtilization >= 1.0
                ? VeyraColors.expenseNegative
                : (snapshot.overallBudgetUtilization >= 0.8 ? VeyraColors.warningAmber : VeyraColors.accentPrimary)

            chartView.data = snapshot.categorySummary.prefix(5).map { item in
                BarChartDatum(
                    label: String(item.category.name.prefix(7)),
                    value: NSDecimalNumber(decimal: item.amount).doubleValue,
                    color: UIColor(hex: item.category.hexColor)
                )
            }

            if let profile, profile.aiDataConsentGranted,
               let bundle = try? await AppServices.shared.aiInsightsRepository.generateInsights(
                   profile: profile, transactions: transactions, budgets: budgets, goals: goals, referenceDate: now
               ),
               let top = bundle.insights.first {
                insightLabel.text = "\(top.title): \(top.summary)"
            } else {
                insightLabel.text = "Enable AI Insights in Settings to analyze your real spending trends."
            }

            self.recentTransactions = snapshot.recentTransactions
            recentTableView.reloadData()
        }
    }

    @IBAction private func didTapAddTransaction(_ sender: Any) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let nav = storyboard.instantiateViewController(withIdentifier: "TransactionEditorNav") as? UINavigationController,
              let editor = nav.topViewController as? TransactionEditorViewController else { return }
        editor.onSaved = { [weak self] in self?.loadDashboard() }
        present(nav, animated: true)
    }

    @IBAction private func didTapBudgetsQuickAction(_ sender: UIButton) {
        tabBarController?.selectedIndex = 2
    }

    @IBAction private func didTapAnalyticsQuickAction(_ sender: UIButton) {
        tabBarController?.selectedIndex = 3
    }

    // MARK: - UITableViewDataSource

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        max(recentTransactions.count, 1)
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "RecentTxCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "RecentTxCell")
        cell.backgroundColor = VeyraColors.surfacePrimary

        if recentTransactions.isEmpty {
            cell.textLabel?.text = "No transactions yet"
            cell.detailTextLabel?.text = "Tap + to log your first income or expense"
            cell.accessoryView = nil
            return cell
        }

        let tx = recentTransactions[indexPath.row]
        cell.textLabel?.text = tx.title
        cell.detailTextLabel?.text = "\(tx.category.name) • \(VeyraDateFormatter.shortDate(tx.occurredAt))"
        let amountLabel = UILabel()
        let sign = tx.type == .income ? "+" : "-"
        amountLabel.text = "\(sign)\(VeyraCurrencyFormatter.format(tx.amount, currencyCode: currencyCode))"
        amountLabel.font = .monospacedDigitSystemFont(ofSize: 14, weight: .semibold)
        amountLabel.textColor = tx.type == .income ? VeyraColors.incomePositive : VeyraColors.textPrimary
        amountLabel.sizeToFit()
        cell.accessoryView = amountLabel
        return cell
    }
}
