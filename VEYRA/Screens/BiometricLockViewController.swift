//
//  BiometricLockViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class BiometricLockViewController: UIViewController {
    @IBOutlet private weak var logoImageView: UIImageView!
    @IBOutlet private weak var statusLabel: UILabel!
    @IBOutlet private weak var unlockButton: UIButton!
    @IBOutlet private weak var signOutButton: UIButton!

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.brandMidnight
        logoImageView.layer.cornerRadius = 20
        logoImageView.clipsToBounds = true
        VeyraUIStyle.stylePrimaryButton(unlockButton)
        statusLabel.text = "Authenticate with Face ID or passcode to unlock your ledger."
        attemptUnlock()
    }

    @IBAction private func didTapUnlock(_ sender: UIButton) {
        attemptUnlock()
    }

    @IBAction private func didTapSignOut(_ sender: UIButton) {
        Task { @MainActor in
            try? await AppServices.shared.authRepository.logout()
            SceneDelegate.current?.showStoryboardScreen(identifier: "AuthVC")
        }
    }

    private func attemptUnlock() {
        Task { @MainActor in
            let success = await AppServices.shared.biometricService.authenticate(reason: "Unlock VEYRA")
            if success {
                SceneDelegate.current?.showStoryboardScreen(identifier: "MainTabBarController")
            } else {
                statusLabel.text = "Verification canceled. Tap Unlock to try again."
            }
        }
    }
}
