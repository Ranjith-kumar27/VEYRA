//
//  VeyraDesignSystem.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import UIKit

/// Semantic UIKit color tokens extracted directly from the VEYRA app icon:
/// - Deep Midnight Navy: #0D152A
/// - Crisp Pure White: #FFFFFF
/// - Emerald Growth & AI Spark: #01D175 (Dark) / #009954 (Light AA Contrast)
public enum VeyraColors {
    public static let brandMidnight = UIColor(hex: "#0D152A")
    public static let brandMidnightElevated = UIColor(hex: "#141F3B")
    public static let brandEmerald = UIColor(hex: "#01D175")
    public static let brandEmeraldLightReadable = UIColor(hex: "#009954")
    public static let brandPureWhite = UIColor(hex: "#FFFFFF")

    public static let backgroundPrimary = UIColor.adaptive(light: "#F5F7FA", dark: "#0D152A")
    public static let surfacePrimary = UIColor.adaptive(light: "#FFFFFF", dark: "#141F3B")
    public static let surfaceSubtle = UIColor.adaptive(light: "#EDF2F7", dark: "#1B294B")
    public static let borderHairline = UIColor.adaptive(light: "#E2E8F0", dark: "#25365F")

    public static let textPrimary = UIColor.adaptive(light: "#0D152A", dark: "#FFFFFF")
    public static let textSecondary = UIColor.adaptive(light: "#475569", dark: "#A3B3D1")
    public static let textTertiary = UIColor.adaptive(light: "#64748B", dark: "#7587AB")

    public static let accentPrimary = UIColor.adaptive(light: "#009954", dark: "#01D175")
    public static let accentPrimarySoft = UIColor.adaptive(light: "#E6F7EF", dark: "#0A2E2A")
    public static let heroCardBackground = UIColor.adaptive(light: "#0D152A", dark: "#141F3B")
    public static let heroCardBorder = UIColor.adaptive(light: "#1E2D52", dark: "#2A3E6D")

    public static let incomePositive = UIColor.adaptive(light: "#009954", dark: "#01D175")
    public static let expenseNegative = UIColor.adaptive(light: "#D93848", dark: "#FF5C6C")
    public static let warningAmber = UIColor.adaptive(light: "#C97A00", dark: "#F5A623")
    public static let infoSteel = UIColor.adaptive(light: "#2563EB", dark: "#5B9BFF")
}

public enum AppearancePreference: String, CaseIterable, Codable, Sendable {
    case system
    case light
    case dark

    public var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    public var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

public extension UIColor {
    static func adaptive(light: String, dark: String) -> UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }

    convenience init(hex: String) {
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
            red: CGFloat(r) / 255.0,
            green: CGFloat(g) / 255.0,
            blue: CGFloat(b) / 255.0,
            alpha: CGFloat(a) / 255.0
        )
    }
}

// MARK: - Storyboard Styling Helpers & Native UIKit Charts

public enum VeyraUIStyle {
    public static func styleCard(_ view: UIView, isHero: Bool = false) {
        view.backgroundColor = isHero ? VeyraColors.heroCardBackground : VeyraColors.surfacePrimary
        view.layer.cornerRadius = 18
        view.layer.borderWidth = 1
        view.layer.borderColor = (isHero ? VeyraColors.heroCardBorder : VeyraColors.borderHairline).cgColor
        view.layer.shadowColor = VeyraColors.brandMidnight.cgColor
        view.layer.shadowOpacity = 0.08
        view.layer.shadowRadius = 10
        view.layer.shadowOffset = CGSize(width: 0, height: 4)
    }

    public static func stylePrimaryButton(_ button: UIButton) {
        button.backgroundColor = VeyraColors.brandEmerald
        button.setTitleColor(VeyraColors.brandMidnight, for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        button.layer.cornerRadius = 14
        button.clipsToBounds = true
    }

    public static func styleSecondaryButton(_ button: UIButton) {
        button.backgroundColor = VeyraColors.surfaceSubtle
        button.setTitleColor(VeyraColors.textPrimary, for: .normal)
        button.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        button.layer.cornerRadius = 12
        button.layer.borderWidth = 1
        button.layer.borderColor = VeyraColors.borderHairline.cgColor
        button.clipsToBounds = true
    }

    public static func styleBrandIcon(_ imageView: UIImageView, cornerRadius: CGFloat = 14) {
        imageView.contentMode = .scaleAspectFit
        imageView.layer.cornerRadius = cornerRadius
        imageView.layer.borderWidth = 1
        imageView.layer.borderColor = UIColor.adaptive(light: "#CBD5E1", dark: "#334776").cgColor
        imageView.clipsToBounds = true
    }

    public static func styleTextField(_ field: UITextField) {
        field.backgroundColor = VeyraColors.surfaceSubtle
        field.textColor = VeyraColors.textPrimary
        field.layer.cornerRadius = 10
        field.layer.borderWidth = 1
        field.layer.borderColor = VeyraColors.borderHairline.cgColor
        let pad = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftView = pad
        field.leftViewMode = .always
    }
}

public struct BarChartDatum {
    public let label: String
    public let value: Double
    public let color: UIColor

    public init(label: String, value: Double, color: UIColor) {
        self.label = label
        self.value = value
        self.color = color
    }
}

/// Pure UIKit CoreGraphics bar chart view usable directly inside Storyboards.
public final class VeyraBarChartView: UIView {
    public var data: [BarChartDatum] = [] {
        didSet { setNeedsDisplay() }
    }

    public override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = .clear
    }

    public override func draw(_ rect: CGRect) {
        guard !data.isEmpty else { return }
        let maxVal = max(data.map(\.value).max() ?? 1, 1)
        let leftMargin: CGFloat = 4
        let rightMargin: CGFloat = 4
        let bottomLabelHeight: CGFloat = 22
        let chartHeight = max(rect.height - bottomLabelHeight - 8, 20)
        let count = CGFloat(data.count)
        let spacing: CGFloat = 10
        let barWidth = max((rect.width - leftMargin - rightMargin - spacing * (count - 1)) / count, 8)

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .medium),
            .foregroundColor: VeyraColors.textSecondary,
            .paragraphStyle: paragraph
        ]

        for (index, item) in data.enumerated() {
            let x = leftMargin + CGFloat(index) * (barWidth + spacing)
            let normalized = CGFloat(max(item.value, 0) / maxVal)
            let barH = max(normalized * chartHeight, 4)
            let barRect = CGRect(x: x, y: chartHeight - barH + 4, width: barWidth, height: barH)
            let path = UIBezierPath(roundedRect: barRect, cornerRadius: 6)
            item.color.setFill()
            path.fill()

            let labelRect = CGRect(x: x - 2, y: rect.height - bottomLabelHeight, width: barWidth + 4, height: bottomLabelHeight)
            (item.label as NSString).draw(in: labelRect, withAttributes: attrs)
        }
    }
}
