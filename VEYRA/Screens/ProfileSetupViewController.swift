//
//  ProfileSetupViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class ProfileSetupViewController: UIViewController {
    @IBOutlet private weak var nameField: UITextField!
    @IBOutlet private weak var countrySegmentedControl: UISegmentedControl!
    @IBOutlet private weak var incomeField: UITextField!
    @IBOutlet private weak var savingsSlider: UISlider!
    @IBOutlet private weak var savingsRateLabel: UILabel!
    @IBOutlet private weak var aiConsentSwitch: UISwitch!
    @IBOutlet private weak var sampleDataSwitch: UISwitch!
    @IBOutlet private weak var saveButton: UIButton!

    private let countries = CountryOption.supported

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        VeyraUIStyle.styleTextField(nameField)
        VeyraUIStyle.styleTextField(incomeField)
        VeyraUIStyle.stylePrimaryButton(saveButton)
        savingsRateLabel.text = "\(Int(savingsSlider.value))%"

        Task { @MainActor in
            if let existing = try? await AppServices.shared.financeRepository.fetchUserProfile() {
                nameField.text = existing.fullName
            }
        }
    }

    @IBAction private func savingsSliderChanged(_ sender: UISlider) {
        let stepped = (sender.value / 5).rounded() * 5
        sender.value = stepped
        savingsRateLabel.text = "\(Int(stepped))%"
    }

    @IBAction private func didTapSave(_ sender: UIButton) {
        let name = (nameField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            presentAlert(title: "Missing Name", message: "Please enter your display name.")
            return
        }

        let selectedIndex = min(max(countrySegmentedControl.selectedSegmentIndex, 0), countries.count - 1)
        let country = countries[selectedIndex]
        let income = InputValidator.parsePositiveAmount(incomeField.text ?? "") ?? 0

        saveButton.isEnabled = false
        Task { @MainActor in
            defer { saveButton.isEnabled = true }
            var profile = (try? await AppServices.shared.financeRepository.fetchUserProfile())
                ?? UserProfile(email: "", fullName: name)
            profile.fullName = name
            profile.countryCode = country.code
            profile.currencyCode = country.defaultCurrency
            profile.monthlyIncomeTarget = income
            profile.savingsTargetPercentage = Double(savingsSlider.value)
            profile.aiDataConsentGranted = aiConsentSwitch.isOn
            profile.updatedAt = Date()

            try? await AppServices.shared.financeRepository.saveUserProfile(profile)
            if sampleDataSwitch.isOn {
                try? await PreviewDataSeeder.seedDemoPortfolio(into: AppServices.shared.financeRepository, profile: profile)
            }
            HapticFeedback.notify(.success)
            SceneDelegate.current?.showStoryboardScreen(identifier: "MainTabBarController")
        }
    }

    private func presentAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
