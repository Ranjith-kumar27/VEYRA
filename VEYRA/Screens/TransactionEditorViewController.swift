//
//  TransactionEditorViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class TransactionEditorViewController: UIViewController {
    @IBOutlet private weak var typeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var titleField: UITextField!
    @IBOutlet private weak var amountField: UITextField!
    @IBOutlet private weak var categoryButton: UIButton!
    @IBOutlet private weak var paymentMethodButton: UIButton!
    @IBOutlet private weak var datePicker: UIDatePicker!
    @IBOutlet private weak var notesField: UITextField!
    @IBOutlet private weak var saveButton: UIButton!

    public var existingTransaction: Transaction?
    public var onSaved: (() -> Void)?

    private var categories: [TransactionCategory] = []
    private var selectedCategory: TransactionCategory?
    private var selectedMethod: PaymentMethod = .card

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        VeyraUIStyle.styleTextField(titleField)
        VeyraUIStyle.styleTextField(amountField)
        VeyraUIStyle.styleTextField(notesField)
        VeyraUIStyle.styleSecondaryButton(categoryButton)
        VeyraUIStyle.styleSecondaryButton(paymentMethodButton)
        VeyraUIStyle.stylePrimaryButton(saveButton)

        if let existing = existingTransaction {
            title = "Edit Transaction"
            typeSegmentedControl.selectedSegmentIndex = existing.type == .income ? 0 : 1
            titleField.text = existing.title
            amountField.text = NSDecimalNumber(decimal: existing.amount).stringValue
            selectedCategory = existing.category
            selectedMethod = existing.paymentMethod
            datePicker.date = existing.occurredAt
            notesField.text = existing.notes
        } else {
            title = "Add Transaction"
            typeSegmentedControl.selectedSegmentIndex = 1
        }
        paymentMethodButton.setTitle("Method: \(selectedMethod.title)", for: .normal)
        loadCategories()
    }

    private var currentType: TransactionType {
        typeSegmentedControl.selectedSegmentIndex == 0 ? .income : .expense
    }

    private func loadCategories() {
        Task { @MainActor in
            try? await AppServices.shared.financeRepository.seedDefaultCategoriesIfNeeded()
            categories = (try? await AppServices.shared.financeRepository.fetchCategories()) ?? TransactionCategory.defaults
            if selectedCategory == nil || selectedCategory?.kind != currentType {
                selectedCategory = categories.first(where: { $0.kind == currentType })
            }
            categoryButton.setTitle("Category: \(selectedCategory?.name ?? "Select")", for: .normal)
        }
    }

    @IBAction private func typeChanged(_ sender: UISegmentedControl) {
        selectedCategory = categories.first(where: { $0.kind == currentType })
        categoryButton.setTitle("Category: \(selectedCategory?.name ?? "Select")", for: .normal)
    }

    @IBAction private func didTapSelectCategory(_ sender: UIButton) {
        let filtered = categories.filter { $0.kind == currentType }
        let sheet = UIAlertController(title: "Select Category", message: nil, preferredStyle: .actionSheet)
        for cat in filtered {
            sheet.addAction(UIAlertAction(title: cat.name, style: .default) { _ in
                self.selectedCategory = cat
                self.categoryButton.setTitle("Category: \(cat.name)", for: .normal)
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    @IBAction private func didTapAddCustomCategory(_ sender: UIButton) {
        let alert = UIAlertController(title: "New Custom Category", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Category Name" }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { _ in
            let name = (alert.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return }
            let newCat = TransactionCategory(
                name: name, symbolName: "tag.fill",
                hexColor: self.currentType == .income ? "#01D175" : "#3B82F6",
                kind: self.currentType, isCustom: true, sortOrder: self.categories.count + 1
            )
            Task { @MainActor in
                try? await AppServices.shared.financeRepository.saveCategory(newCat)
                self.selectedCategory = newCat
                self.loadCategories()
            }
        })
        present(alert, animated: true)
    }

    @IBAction private func didTapSelectPaymentMethod(_ sender: UIButton) {
        let sheet = UIAlertController(title: "Payment Method", message: nil, preferredStyle: .actionSheet)
        for method in PaymentMethod.allCases {
            sheet.addAction(UIAlertAction(title: method.title, style: .default) { _ in
                self.selectedMethod = method
                self.paymentMethodButton.setTitle("Method: \(method.title)", for: .normal)
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    @IBAction private func didTapCancel(_ sender: UIBarButtonItem) {
        dismiss(animated: true)
    }

    @IBAction private func didTapSave(_ sender: UIButton) {
        let cleanTitle = (titleField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty,
              let amount = InputValidator.parsePositiveAmount(amountField.text ?? ""),
              let category = selectedCategory ?? categories.first(where: { $0.kind == currentType }) else {
            let alert = UIAlertController(title: "Invalid Entry", message: "Enter a valid title and positive amount.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        let tx = Transaction(
            id: existingTransaction?.id ?? UUID(),
            title: cleanTitle,
            amount: amount,
            type: currentType,
            category: category,
            occurredAt: datePicker.date,
            paymentMethod: selectedMethod,
            notes: notesField.text ?? "",
            syncVersion: (existingTransaction?.syncVersion ?? 0) + 1,
            createdAt: existingTransaction?.createdAt ?? Date(),
            updatedAt: Date()
        )

        saveButton.isEnabled = false
        Task { @MainActor in
            defer { saveButton.isEnabled = true }
            try? await AppServices.shared.financeRepository.saveTransaction(tx)
            if tx.type == .expense {
                await checkBudgetThresholds(for: tx.occurredAt)
            }
            HapticFeedback.notify(.success)
            onSaved?()
            dismiss(animated: true)
        }
    }

    private func checkBudgetThresholds(for date: Date) async {
        guard let profile = try? await AppServices.shared.financeRepository.fetchUserProfile(),
              profile.notificationPreferences.budgetThresholdsEnabled || profile.notificationPreferences.overspendingAlertsEnabled else { return }
        let cal = Calendar.current
        let month = cal.component(.month, from: date)
        let year = cal.component(.year, from: date)
        guard let budgets = try? await AppServices.shared.financeRepository.fetchBudgets(month: month, year: year),
              let txs = try? await AppServices.shared.financeRepository.fetchTransactions(filter: nil) else { return }
        for item in BudgetProgressUseCase(calendar: cal).evaluate(budgets: budgets, transactions: txs) {
            let pct = Int((item.utilizationRatio * 100).rounded())
            if item.healthState == .exceeded && profile.notificationPreferences.overspendingAlertsEnabled {
                await AppServices.shared.notificationService.scheduleBudgetAlert(budgetName: item.budget.name, percentUsed: pct, isOverspent: true)
            } else if item.healthState == .approachingLimit && profile.notificationPreferences.budgetThresholdsEnabled {
                await AppServices.shared.notificationService.scheduleBudgetAlert(budgetName: item.budget.name, percentUsed: pct, isOverspent: false)
            }
        }
    }
}
