//
//  VEYRAUITests.swift
//  VEYRAUITests
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import XCTest

final class VEYRAUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testOnboardingNavigationToAuthentication() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        let skipButton = app.buttons["onboarding.skip"]
        if skipButton.waitForExistence(timeout: 5) {
            skipButton.tap()
        } else {
            let continueButton = app.buttons["onboarding.continue"]
            if continueButton.waitForExistence(timeout: 3) {
                continueButton.tap()
                continueButton.tap()
                app.buttons["onboarding.get_started"].tap()
            }
        }

        XCTAssertTrue(app.segmentedControls["auth.mode_picker"].waitForExistence(timeout: 5))
    }
}
