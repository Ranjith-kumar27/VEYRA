//
//  VeyraTypography.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

/// Dynamic Type-compatible typography scale tailored for clarity in financial numbers and labels.
public enum VeyraTypography {

    public static let heroBalance = Font.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit()
    public static let titleLarge = Font.system(.title, design: .default, weight: .bold)
    public static let titleMedium = Font.system(.title2, design: .default, weight: .semibold)
    public static let titleSmall = Font.system(.title3, design: .default, weight: .semibold)

    public static let headline = Font.system(.headline, design: .default, weight: .semibold)
    public static let body = Font.system(.body, design: .default, weight: .regular)
    public static let bodyMedium = Font.system(.body, design: .default, weight: .medium)
    public static let callout = Font.system(.callout, design: .default, weight: .regular)
    public static let subheadline = Font.system(.subheadline, design: .default, weight: .medium)
    public static let caption = Font.system(.caption, design: .default, weight: .regular)
    public static let captionBold = Font.system(.caption, design: .default, weight: .semibold)

    public static let numericTitle = Font.system(.title2, design: .rounded, weight: .bold).monospacedDigit()
    public static let numericBody = Font.system(.body, design: .rounded, weight: .semibold).monospacedDigit()
    public static let numericCaption = Font.system(.caption, design: .rounded, weight: .medium).monospacedDigit()
}
