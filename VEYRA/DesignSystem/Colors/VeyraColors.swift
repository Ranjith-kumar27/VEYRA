//
//  VeyraColors.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI
import UIKit

/// Semantic color system derived directly from the VEYRA app icon:
/// - Deep Midnight Navy: #0D152A
/// - Crisp Pure White: #FFFFFF
/// - Emerald Growth & AI Spark: #01D175 (Dark) / #009954 (Light AA Contrast)
public enum VeyraColors {

    // MARK: - Brand Primitives (Exact Icon Palette)

    public static let brandMidnight = Color(hex: "#0D152A")
    public static let brandMidnightElevated = Color(hex: "#141F3B")
    public static let brandMidnightCard = Color(hex: "#192647")
    public static let brandEmerald = Color(hex: "#01D175")
    public static let brandEmeraldSpark = Color(hex: "#01D477")
    public static let brandEmeraldLightReadable = Color(hex: "#009954")
    public static let brandPureWhite = Color(hex: "#FFFFFF")

    // MARK: - Adaptive Backgrounds

    public static let backgroundPrimary = Color.adaptive(
        light: "#F5F7FA",
        dark: "#0D152A"
    )

    public static let backgroundSecondary = Color.adaptive(
        light: "#EDF1F7",
        dark: "#121C36"
    )

    public static let surfacePrimary = Color.adaptive(
        light: "#FFFFFF",
        dark: "#141F3B"
    )

    public static let surfaceElevated = Color.adaptive(
        light: "#FFFFFF",
        dark: "#1B294B"
    )

    public static let surfaceSubtle = Color.adaptive(
        light: "#F0F4F9",
        dark: "#1D2C50"
    )

    // MARK: - Adaptive Borders & Dividers

    public static let borderHairline = Color.adaptive(
        light: "#E2E8F0",
        dark: "#25365F"
    )

    public static let borderFocused = Color.adaptive(
        light: "#0D152A",
        dark: "#01D175"
    )

    // MARK: - Adaptive Typography

    public static let textPrimary = Color.adaptive(
        light: "#0D152A",
        dark: "#FFFFFF"
    )

    public static let textSecondary = Color.adaptive(
        light: "#475569",
        dark: "#A3B3D1"
    )

    public static let textTertiary = Color.adaptive(
        light: "#64748B",
        dark: "#7587AB"
    )

    // MARK: - Semantic Financial Accents

    public static let accentPrimary = Color.adaptive(
        light: "#009954",
        dark: "#01D175"
    )

    public static let accentPrimarySoft = Color.adaptive(
        light: "#E6F7EF",
        dark: "#0A2E2A"
    )

    public static let heroCardBackground = Color.adaptive(
        light: "#0D152A",
        dark: "#141F3B"
    )

    public static let heroCardBorder = Color.adaptive(
        light: "#1E2D52",
        dark: "#2A3E6D"
    )

    public static let incomePositive = Color.adaptive(
        light: "#009954",
        dark: "#01D175"
    )

    public static let expenseNegative = Color.adaptive(
        light: "#D93848",
        dark: "#FF5C6C"
    )

    public static let warningAmber = Color.adaptive(
        light: "#C97A00",
        dark: "#F5A623"
    )

    public static let infoSteel = Color.adaptive(
        light: "#2563EB",
        dark: "#5B9BFF"
    )

    // MARK: - Chart Palette (Harmonized with Midnight & Emerald)

    public static let chartPalette: [Color] = [
        brandEmerald,
        Color(hex: "#3B82F6"),
        Color(hex: "#8B5CF6"),
        Color(hex: "#F59E0B"),
        Color(hex: "#EC4899"),
        Color(hex: "#14B8A6"),
        Color(hex: "#64748B")
    ]
}

public extension Color {
    static func adaptive(light: String, dark: String) -> Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(Color(hex: dark))
                : UIColor(Color(hex: light))
        })
    }

    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch sanitized.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 13, 21, 42)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}
