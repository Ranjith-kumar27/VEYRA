//
//  TransactionsViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class TransactionsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate {
    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var typeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var tableView: UITableView!

    private var sections: [(title: String, items: [Transaction])] = []
    private var filter = TransactionFilter()
    private var currencyCode = "INR"

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        searchBar.delegate = self
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadTransactions()
    }

    private func loadTransactions() {
        Task { @MainActor in
            let profile = try? await AppServices.shared.financeRepository.fetchUserProfile()
            self.currencyCode = profile?.currencyCode ?? "INR"
            let txs = (try? await AppServices.shared.financeRepository.fetchTransactions(filter: filter)) ?? []
            let grouped = Dictionary(grouping: txs) { VeyraDateFormatter.monthKey(for: $0.occurredAt) }
            self.sections = grouped.keys.sorted(by: >).map { key in
                let items = grouped[key] ?? []
                let title = items.first.map { VeyraDateFormatter.monthYear($0.occurredAt) } ?? key
                return (title, items)
            }
            tableView.reloadData()
        }
    }

    @IBAction private func typeFilterChanged(_ sender: UISegmentedControl) {
        switch sender.selectedSegmentIndex {
        case 1: filter.type = .income
        case 2: filter.type = .expense
        default: filter.type = nil
        }
        loadTransactions()
    }

    @IBAction private func didTapSort(_ sender: UIBarButtonItem) {
        let sheet = UIAlertController(title: "Sort Transactions", message: nil, preferredStyle: .actionSheet)
        for order in TransactionSortOrder.allCases {
            sheet.addAction(UIAlertAction(title: order.title, style: .default) { _ in
                self.filter.sortOrder = order
                self.loadTransactions()
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    @IBAction private func didTapAdd(_ sender: UIBarButtonItem) {
        presentEditor(existing: nil)
    }

    private func presentEditor(existing: Transaction?) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let nav = storyboard.instantiateViewController(withIdentifier: "TransactionEditorNav") as? UINavigationController,
              let editor = nav.topViewController as? TransactionEditorViewController else { return }
        editor.existingTransaction = existing
        editor.onSaved = { [weak self] in self?.loadTransactions() }
        present(nav, animated: true)
    }

    // MARK: - Search

    public func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        filter.searchText = searchText
        loadTransactions()
    }

    // MARK: - TableView

    public func numberOfSections(in tableView: UITableView) -> Int {
        max(sections.count, 1)
    }

    public func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections.isEmpty ? nil : sections[section].title
    }

    public func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections.isEmpty ? 1 : sections[section].items.count
    }

    public func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "TransactionCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "TransactionCell")
        cell.backgroundColor = VeyraColors.surfacePrimary

        if sections.isEmpty {
            cell.textLabel?.text = "No matching transactions"
            cell.detailTextLabel?.text = "Tap + to add an entry"
            cell.accessoryView = nil
            return cell
        }

        let tx = sections[indexPath.section].items[indexPath.row]
        cell.textLabel?.text = tx.title
        cell.detailTextLabel?.text = "\(tx.category.name) • \(tx.paymentMethod.title) • \(VeyraDateFormatter.shortDate(tx.occurredAt))"

        let amountLabel = UILabel()
        let sign = tx.type == .income ? "+" : "-"
        amountLabel.text = "\(sign)\(VeyraCurrencyFormatter.format(tx.amount, currencyCode: currencyCode))"
        amountLabel.font = .monospacedDigitSystemFont(ofSize: 14, weight: .semibold)
        amountLabel.textColor = tx.type == .income ? VeyraColors.incomePositive : VeyraColors.textPrimary
        amountLabel.sizeToFit()
        cell.accessoryView = amountLabel
        return cell
    }

    public func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard !sections.isEmpty else { return }
        let tx = sections[indexPath.section].items[indexPath.row]
        let alert = UIAlertController(
            title: tx.title,
            message: "\(tx.category.name)\n\(VeyraDateFormatter.dateTime(tx.occurredAt))\n\(tx.notes)",
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(title: "Edit", style: .default) { _ in
            self.presentEditor(existing: tx)
        })
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in
            Task { @MainActor in
                try? await AppServices.shared.financeRepository.deleteTransaction(id: tx.id)
                self.loadTransactions()
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
}
