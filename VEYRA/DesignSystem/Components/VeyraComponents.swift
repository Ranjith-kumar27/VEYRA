//
//  VeyraComponents.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

// MARK: - Card Container

public struct VeyraCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    private let padding: CGFloat
    private let backgroundColor: Color
    private let borderColor: Color
    private let content: Content

    public init(
        padding: CGFloat = VeyraSpacing.md,
        backgroundColor: Color = VeyraColors.surfacePrimary,
        borderColor: Color = VeyraColors.borderHairline,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.backgroundColor = backgroundColor
        self.borderColor = borderColor
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VeyraRadius.lg, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .shadow(
                color: VeyraElevation.cardShadow(for: colorScheme),
                radius: 10,
                x: 0,
                y: 4
            )
    }
}

// MARK: - Buttons

public struct VeyraPrimaryButton: View {
    private let title: String
    private let icon: String?
    private let isLoading: Bool
    private let isDisabled: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        icon: String? = nil,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }

    public var body: some View {
        Button {
            HapticFeedback.impact(.light)
            action()
        } label: {
            HStack(spacing: VeyraSpacing.xs) {
                if isLoading {
                    ProgressView()
                        .tint(VeyraColors.brandMidnight)
                } else {
                    if let icon {
                        Image(systemName: icon)
                    }
                    Text(title)
                        .font(VeyraTypography.headline)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
            .foregroundStyle(VeyraColors.brandMidnight)
            .background(isDisabled ? VeyraColors.brandEmerald.opacity(0.4) : VeyraColors.brandEmerald)
            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous))
        }
        .disabled(isDisabled || isLoading)
        .accessibilityAddTraits(.isButton)
    }
}

public struct VeyraSecondaryButton: View {
    private let title: String
    private let icon: String?
    private let action: () -> Void

    public init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    public var body: some View {
        Button {
            HapticFeedback.impact(.light)
            action()
        } label: {
            HStack(spacing: VeyraSpacing.xs) {
                if let icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .font(VeyraTypography.headline)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .foregroundStyle(VeyraColors.textPrimary)
            .background(VeyraColors.surfaceSubtle)
            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous)
                    .stroke(VeyraColors.borderHairline, lineWidth: 1)
            )
        }
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Form Inputs

public struct VeyraTextField: View {
    private let label: String
    private let placeholder: String
    private let systemImage: String?
    private let isSecure: Bool
    private let keyboardType: UIKeyboardType
    @Binding private var text: String
    @State private var revealPassword = false

    public init(
        label: String,
        placeholder: String,
        text: Binding<String>,
        systemImage: String? = nil,
        isSecure: Bool = false,
        keyboardType: UIKeyboardType = .default
    ) {
        self.label = label
        self.placeholder = placeholder
        self._text = text
        self.systemImage = systemImage
        self.isSecure = isSecure
        self.keyboardType = keyboardType
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: VeyraSpacing.xxs + 2) {
            Text(label)
                .font(VeyraTypography.captionBold)
                .foregroundStyle(VeyraColors.textSecondary)

            HStack(spacing: VeyraSpacing.xs) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(VeyraColors.textTertiary)
                        .frame(width: 20)
                }

                if isSecure && !revealPassword {
                    SecureField(placeholder, text: $text)
                        .font(VeyraTypography.body)
                        .textInputAutocapitalization(.never)
                } else {
                    TextField(placeholder, text: $text)
                        .font(VeyraTypography.body)
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(keyboardType == .emailAddress ? .never : .sentences)
                        .autocorrectionDisabled(keyboardType == .emailAddress)
                }

                if isSecure {
                    Button {
                        revealPassword.toggle()
                    } label: {
                        Image(systemName: revealPassword ? "eye.slash" : "eye")
                            .foregroundStyle(VeyraColors.textTertiary)
                    }
                    .accessibilityLabel(revealPassword ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, VeyraSpacing.sm)
            .frame(minHeight: 48)
            .background(VeyraColors.surfaceSubtle)
            .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VeyraRadius.sm, style: .continuous)
                    .stroke(VeyraColors.borderHairline, lineWidth: 1)
            )
        }
    }
}

// MARK: - Progress Bar

public struct VeyraProgressBar: View {
    public let progress: Double
    public let tint: Color
    public let height: CGFloat

    public init(progress: Double, tint: Color = VeyraColors.accentPrimary, height: CGFloat = 8) {
        self.progress = min(max(progress, 0), 1)
        self.tint = tint
        self.height = height
    }

    public var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(VeyraColors.surfaceSubtle)
                Capsule()
                    .fill(tint)
                    .frame(width: geometry.size.width * progress)
                    .animation(.easeOut(duration: 0.35), value: progress)
            }
        }
        .frame(height: height)
        .accessibilityValue("\(Int(progress * 100)) percent")
    }
}

// MARK: - State Components (Loading, Empty, Error, Badge)

public struct VeyraBadge: View {
    public let text: String
    public let foreground: Color
    public let background: Color

    public init(_ text: String, foreground: Color = VeyraColors.accentPrimary, background: Color = VeyraColors.accentPrimarySoft) {
        self.text = text
        self.foreground = foreground
        self.background = background
    }

    public var body: some View {
        Text(text)
            .font(VeyraTypography.captionBold)
            .foregroundStyle(foreground)
            .padding(.horizontal, VeyraSpacing.xs + 2)
            .padding(.vertical, VeyraSpacing.xxs)
            .background(background)
            .clipShape(Capsule())
    }
}

public struct VeyraEmptyStateView: View {
    public let icon: String
    public let title: String
    public let message: String
    public let actionTitle: String?
    public let action: (() -> Void)?

    public init(
        icon: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VeyraCard {
            VStack(spacing: VeyraSpacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(VeyraColors.accentPrimary)
                    .padding(VeyraSpacing.sm)
                    .background(VeyraColors.accentPrimarySoft)
                    .clipShape(Circle())

                Text(title)
                    .font(VeyraTypography.headline)
                    .foregroundStyle(VeyraColors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(VeyraTypography.callout)
                    .foregroundStyle(VeyraColors.textSecondary)
                    .multilineTextAlignment(.center)

                if let actionTitle, let action {
                    VeyraPrimaryButton(actionTitle, action: action)
                        .padding(.top, VeyraSpacing.xxs)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, VeyraSpacing.md)
        }
    }
}

public struct VeyraErrorBanner: View {
    public let message: String
    public let retryAction: (() -> Void)?

    public init(message: String, retryAction: (() -> Void)? = nil) {
        self.message = message
        self.retryAction = retryAction
    }

    public var body: some View {
        HStack(spacing: VeyraSpacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(VeyraColors.expenseNegative)
            Text(message)
                .font(VeyraTypography.caption)
                .foregroundStyle(VeyraColors.textPrimary)
            Spacer()
            if let retryAction {
                Button("Retry", action: retryAction)
                    .font(VeyraTypography.captionBold)
                    .foregroundStyle(VeyraColors.accentPrimary)
            }
        }
        .padding(VeyraSpacing.sm)
        .background(VeyraColors.expenseNegative.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous)
                .stroke(VeyraColors.expenseNegative.opacity(0.35), lineWidth: 1)
        )
    }
}

public struct VeyraLoadingSkeleton: View {
    @State private var shimmer = false

    public init() {}

    public var body: some View {
        VStack(spacing: VeyraSpacing.md) {
            RoundedRectangle(cornerRadius: VeyraRadius.lg, style: .continuous)
                .fill(VeyraColors.surfaceSubtle)
                .frame(height: 150)
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: VeyraRadius.md, style: .continuous)
                    .fill(VeyraColors.surfaceSubtle)
                    .frame(height: 72)
            }
        }
        .opacity(shimmer ? 0.55 : 0.95)
        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: shimmer)
        .onAppear { shimmer = true }
    }
}
