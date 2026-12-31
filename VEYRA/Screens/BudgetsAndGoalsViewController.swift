//
//  BudgetsAndGoalsViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class BudgetsAndGoalsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    @IBOutlet private weak var modeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var summaryCardView: UIView!
    @IBOutlet private weak var summaryTitleLabel: UILabel!
    @IBOutlet private weak var summaryDetailLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!

    private var budgetProgress: [BudgetProgress] = []
    private var goals: [SavingsGoal] = []
    private var currencyCode = "INR"

    private var isGoalsMode: Bool { modeSegmentedControl.selectedSegmentIndex == 1 }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        VeyraUIStyle.styleCard(summaryCardView, isHero: true)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadData()
    }

    private func loadData() {
        Task { @MainActor in
            let now = Date()
            let cal = Calendar.current
            let month = cal.component(.month, from: now)
            let year = cal.component(.year, from: now)

            let profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
            self.currencyCode = profile?.currencyCode ?? "INR"
            let txs = (try? await AppServices.shared.financeRepository.fetchTransactions(filter: nil)) ?? []
            let budgets = (try? await AppServices.shared.financeRepository.fetchBudgets(month: month, year: year)) ?? []
            self.budgetProgress = BudgetProgressUseCase(calendar: cal).evaluate(budgets: budgets, transactions: txs)
            self.goals = (try? await AppServices.shared.financeRepository.fetchSavingsGoals()) ?? []
            updateSummaryCard()
            tableView.reloadData()
        }
    }

    private func updateSummaryCard() {
        if isGoalsMode {
            let totalSaved = goals.reduce(Decimal.zero) { $0 + $1.currentAmount }
            summaryTitleLabel.text = "Total Savings Goals"
            summaryDetailLabel.text = "\(VeyraCurrencyFormatter.format(totalSaved, currencyCode: currencyCode)) across \(goals.count) goal(s)"
        } else {
            let spent = budgetProgress.reduce(Decimal.zero) { $0 + $1.spentAmount }
            let limit = budgetProgress.reduce(Decimal.zero) { $0 + $1.budget.limitAmount }
            let overspent = budgetProgress.filter { $0.healthState == .exceeded }.count
            summaryTitleLabel.text = "\(VeyraDateFormatter.monthYear(Date())) Budgets"
            summaryDetailLabel.text = "Spent \(VeyraCurrencyFormatter.compact(spent, currencyCode: currencyCode)) of \(VeyraCurrencyFormatter.compact(limit, currencyCode: currencyCode)) • \(overspent) overspent"
        }
    }

    @IBAction private func modeChanged(_ sender: UISegmentedControl) {
        updateSummaryCard()
        tableView.reloadData()
    }

    @IBAction private func didTapAdd(_ sender: UIBarButtonItem) {
        if isGoalsMode {
            presentCreateGoalAlert()
        } else {
            presentCreateBudgetAlert()
        }
    }

    private func presentCreateBudgetAlert() {
        let alert = UIAlertController(title: "New Monthly Budget", message: "Creates an overall or category limit for this month.", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Budget Name (e.g. Dining & Coffee)" }
        alert.addTextField { $0.placeholder = "Monthly Limit"; $0.keyboardType = .decimalPad }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { _ in
            let name = (alert.textFields?[0].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, let limit = InputValidator.parsePositiveAmount(alert.textFields?[1].text ?? "") else { return }
            let now = Date()
            let cal = Calendar.current
            Task { @MainActor in
                let categories = (try? await AppServices.shared.financeRepository.fetchCategories()) ?? []
                let matchedCat = categories.first(where: { $0.name.localizedCaseInsensitiveContains(name) && $0.kind == .expense })
                let budget = Budget(
                    name: name, limitAmount: limit,
                    month: cal.component(.month, from: now), year: cal.component(.year, from: now),
                    category: matchedCat
                )
                try? await AppServices.shared.financeRepository.saveBudget(budget)
                self.loadData()
            }
        })
        present(alert, animated: true)
    }

    private func presentCreateGoalAlert() {
        let alert = UIAlertController(title: "New Savings Goal", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Goal Title (e.g. Emergency Reserve)" }
        alert.addTextField { $0.placeholder = "Target Amount"; $0.keyboardType = .decimalPad }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Create", style: .default) { _ in
            let title = (alert.textFields?[0].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, let target = InputValidator.parsePositiveAmount(alert.textFields?[1].text ?? "") else { return }
            let targetDate = Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date()
            Task { @MainActor in
                try? await AppServices.shared.financeRepository.saveSavingsGoal(
                    SavingsGoal(title: title, targetAmount: target, targetDate: targetDate)
                )
                self.loadData()
            }
        })
        present(alert, animated: true)
    }

    // MARK: - UITableView

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let count = isGoalsMode ? goals.count : budgetProgress.count
        return max(count, 1)
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PlanCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "PlanCell")
        cell.backgroundColor = VeyraColors.surfacePrimary

        if isGoalsMode {
            if goals.isEmpty {
                cell.textLabel?.text = "No savings goals yet"
                cell.detailTextLabel?.text = "Tap + to create your first goal"
                cell.accessoryType = .none
                return cell
            }
            let goal = goals[indexPath.row]
            let pct = Int((goal.progressRatio * 100).rounded())
            cell.textLabel?.text = "\(goal.title) (\(pct)%)"
            cell.detailTextLabel?.text = "\(VeyraCurrencyFormatter.format(goal.currentAmount, currencyCode: currencyCode)) of \(VeyraCurrencyFormatter.format(goal.targetAmount, currencyCode: currencyCode))"
            cell.accessoryType = .disclosureIndicator
            return cell
        } else {
            if budgetProgress.isEmpty {
                cell.textLabel?.text = "No budgets for this month"
                cell.detailTextLabel?.text = "Tap + to add a monthly or category budget"
                cell.accessoryType = .none
                return cell
            }
            let item = budgetProgress[indexPath.row]
            let pct = Int((item.utilizationRatio * 100).rounded())
            cell.textLabel?.text = "\(item.budget.name) (\(pct)%)"
            cell.detailTextLabel?.text = "Spent \(VeyraCurrencyFormatter.format(item.spentAmount, currencyCode: currencyCode)) • Left \(VeyraCurrencyFormatter.format(item.remainingAmount, currencyCode: currencyCode))"
            cell.detailTextLabel?.textColor = item.healthState == .exceeded ? VeyraColors.expenseNegative : VeyraColors.textSecondary
            cell.accessoryType = .disclosureIndicator
            return cell
        }
    }

    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if isGoalsMode, !goals.isEmpty {
            let goal = goals[indexPath.row]
            let sheet = UIAlertController(title: goal.title, message: "Contributions: \(goal.contributions.count)", preferredStyle: .actionSheet)
            sheet.addAction(UIAlertAction(title: "Add Contribution", style: .default) { _ in
                let contribAlert = UIAlertController(title: "Add Funds to \(goal.title)", message: nil, preferredStyle: .alert)
                contribAlert.addTextField { $0.placeholder = "Amount"; $0.keyboardType = .decimalPad }
                contribAlert.addTextField { $0.placeholder = "Note (optional)" }
                contribAlert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
                contribAlert.addAction(UIAlertAction(title: "Add", style: .default) { _ in
                    guard let amt = InputValidator.parsePositiveAmount(contribAlert.textFields?[0].text ?? "") else { return }
                    let note = contribAlert.textFields?[1].text ?? ""
                    Task { @MainActor in
                        let updated = try? await AppServices.shared.financeRepository.addContribution(GoalContribution(amount: amt, note: note), toGoalID: goal.id)
                        if let updated, updated.isCompleted {
                            await AppServices.shared.notificationService.scheduleGoalCompletion(goalTitle: updated.title)
                        }
                        self.loadData()
                    }
                })
                self.present(contribAlert, animated: true)
            })
            sheet.addAction(UIAlertAction(title: "Delete Goal", style: .destructive) { _ in
                Task { @MainActor in
                    try? await AppServices.shared.financeRepository.deleteSavingsGoal(id: goal.id)
                    self.loadData()
                }
            })
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(sheet, animated: true)
        } else if !isGoalsMode, !budgetProgress.isEmpty {
            let item = budgetProgress[indexPath.row]
            let sheet = UIAlertController(title: item.budget.name, message: nil, preferredStyle: .actionSheet)
            sheet.addAction(UIAlertAction(title: "Delete Budget", style: .destructive) { _ in
                Task { @MainActor in
                    try? await AppServices.shared.financeRepository.deleteBudget(id: item.budget.id)
                    self.loadData()
                }
            })
            sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(sheet, animated: true)
        }
    }
}
