//
//  View+ScaledFont.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import SwiftUI

// A system font that grows or shrinks with the Larger Text setting of the iPad.
private struct ScaledFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    init(size: CGFloat, weight: Font.Weight, design: Font.Design) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: Theme.textStyle(forSize: size))
        self.weight = weight
        self.design = design
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: design))
    }
}

// Keeps a line of text to a few lines at the normal size, and lets it wrap onto more lines once the iPad's Larger Text is in the accessibility sizes.
private struct WrapsAtLargeText: ViewModifier {
    let normal: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        content.lineLimit(typeSize.isAccessibilitySize ? 4 : normal)
    }
}

extension View {
    func wrapsAtLargeText(normal: Int = 1) -> some View {
        modifier(WrapsAtLargeText(normal: normal))
    }

    func scaledFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFont(size: size, weight: weight, design: design))
    }
}

extension Theme {
    static func textStyle(forSize size: CGFloat) -> Font.TextStyle {
        switch size {
        case 40...: .largeTitle
        case 28...: .title
        case 20...: .title3
        default: .body
        }
    }

    static let maxGrowth: CGFloat = 1.6

    static func grown(_ growth: CGFloat) -> CGFloat {
        min(max(growth, 1), maxGrowth)
    }
}
