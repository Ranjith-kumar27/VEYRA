//
//  VeyraBrandMark.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import SwiftUI

/// Displays the official VEYRA brand icon directly from the unmodified supplied PNG asset.
public struct VeyraBrandMark: View {
    public let size: CGFloat
    public let cornerRadius: CGFloat

    public init(size: CGFloat = 56, cornerRadius: CGFloat? = nil) {
        self.size = size
        self.cornerRadius = cornerRadius ?? (size * 0.225)
    }

    public var body: some View {
        Image("BrandLogo")
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(VeyraColors.borderHairline.opacity(0.4), lineWidth: 1)
            )
            .accessibilityLabel("VEYRA Brand Icon")
    }
}
