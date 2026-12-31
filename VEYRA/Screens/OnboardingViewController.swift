//
//  OnboardingViewController.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

public final class OnboardingViewController: UIViewController {
    @IBOutlet private weak var logoImageView: UIImageView!
    @IBOutlet private weak var heroCardView: UIView!
    @IBOutlet private weak var badgeLabel: UILabel!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var pageControl: UIPageControl!
    @IBOutlet private weak var continueButton: UIButton!
    @IBOutlet private weak var skipButton: UIButton!

    private var currentSlide = 0
    private let slides: [(badge: String, title: String, subtitle: String)] = [
        ("VEYRA", "Your Money.\nYour Future.", "A calm, intelligent command center for cash flow, smart budgets, and savings goals."),
        ("SMART BUDGETING", "Spend With\nPrecision.", "Set monthly category limits, monitor utilization in real time, and catch overspending early."),
        ("PRIVATE AI INSIGHTS", "Guidance Grounded\nin Real Data.", "Spot unusual spending spikes and savings opportunities with Keychain & Face ID security.")
    ]

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = VeyraColors.backgroundPrimary
        VeyraUIStyle.styleCard(heroCardView, isHero: true)
        VeyraUIStyle.stylePrimaryButton(continueButton)
        logoImageView.layer.cornerRadius = 16
        logoImageView.clipsToBounds = true
        pageControl.numberOfPages = slides.count
        renderSlide()
    }

    private func renderSlide() {
        let slide = slides[currentSlide]
        badgeLabel.text = slide.badge
        badgeLabel.textColor = VeyraColors.brandEmerald
        titleLabel.text = slide.title
        titleLabel.textColor = VeyraColors.brandPureWhite
        subtitleLabel.text = slide.subtitle
        subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.78)
        pageControl.currentPage = currentSlide
        let isLast = currentSlide == slides.count - 1
        continueButton.setTitle(isLast ? "Get Started" : "Continue", for: .normal)
        skipButton.isHidden = isLast
    }

    @IBAction private func didTapContinue(_ sender: UIButton) {
        HapticFeedback.impact(.light)
        if currentSlide < slides.count - 1 {
            currentSlide += 1
            renderSlide()
        } else {
            SceneDelegate.current?.markOnboardingComplete()
        }
    }

    @IBAction private func didTapSkip(_ sender: UIButton) {
        SceneDelegate.current?.markOnboardingComplete()
    }
}
