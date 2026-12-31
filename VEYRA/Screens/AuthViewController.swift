//
//  AuthViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class AuthViewController: UIViewController {
    @IBOutlet private weak var logoImageView: UIImageView!
    @IBOutlet private weak var modeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var fullNameField: UITextField!
    @IBOutlet private weak var emailField: UITextField!
    @IBOutlet private weak var passwordField: UITextField!
    @IBOutlet private weak var forgotPasswordButton: UIButton!
    @IBOutlet private weak var submitButton: UIButton!
    @IBOutlet private weak var statusLabel: UILabel!

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        logoImageView.layer.cornerRadius = 12
        logoImageView.clipsToBounds = true
        VeyraUIStyle.styleTextField(fullNameField)
        VeyraUIStyle.styleTextField(emailField)
        VeyraUIStyle.styleTextField(passwordField)
        VeyraUIStyle.stylePrimaryButton(submitButton)
        statusLabel.text = nil
        updateModeUI()
    }

    private var isSignUpMode: Bool {
        modeSegmentedControl.selectedSegmentIndex == 1
    }

    private func updateModeUI() {
        fullNameField.isHidden = !isSignUpMode
        forgotPasswordButton.isHidden = isSignUpMode
        submitButton.setTitle(isSignUpMode ? "Create Account" : "Sign In", for: .normal)
    }

    @IBAction private func modeChanged(_ sender: UISegmentedControl) {
        statusLabel.text = nil
        updateModeUI()
    }

    @IBAction private func didTapForgotPassword(_ sender: UIButton) {
        let alert = UIAlertController(title: "Reset Password", message: "Enter your account email.", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "name@example.com"; $0.text = self.emailField.text }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Send", style: .default) { _ in
            let email = alert.textFields?.first?.text ?? ""
            Task { @MainActor in
                do {
                    try await AppServices.shared.authRepository.requestPasswordReset(email: email)
                    self.statusLabel.textColor = VeyraColors.accentPrimary
                    self.statusLabel.text = "Recovery instructions sent if account exists."
                } catch {
                    self.statusLabel.textColor = VeyraColors.expenseNegative
                    self.statusLabel.text = error.localizedDescription
                }
            }
        })
        present(alert, animated: true)
    }

    @IBAction private func didTapSubmit(_ sender: UIButton) {
        let email = emailField.text ?? ""
        let password = passwordField.text ?? ""
        let fullName = fullNameField.text ?? ""
        submitButton.isEnabled = false
        statusLabel.text = nil

        Task { @MainActor in
            defer { submitButton.isEnabled = true }
            do {
                if isSignUpMode {
                    _ = try await AppServices.shared.authRepository.signUp(email: email, password: password, fullName: fullName)
                    HapticFeedback.notify(.success)
                    SceneDelegate.current?.showStoryboardScreen(identifier: "ProfileSetupVC")
                } else {
                    _ = try await AppServices.shared.authRepository.signIn(email: email, password: password)
                    HapticFeedback.notify(.success)
                    await SceneDelegate.current?.routeInitialScreen()
                }
            } catch {
                HapticFeedback.notify(.error)
                statusLabel.textColor = VeyraColors.expenseNegative
                statusLabel.text = error.localizedDescription
            }
        }
    }
}
