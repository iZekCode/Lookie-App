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
    // Use for text that sits in a box which can grow taller, so Larger Text is never cut short or squeezed small.
    func wrapsAtLargeText(normal: Int = 1) -> some View {
        modifier(WrapsAtLargeText(normal: normal))
    }

    // Use in place of `.scaledFont(size:)`, which would stay the same size whatever the Larger Text setting is.
    func scaledFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFont(size: size, weight: weight, design: design))
    }
}

extension Theme {
    // Big text grows less than small text when Larger Text is on, the way the system's own text styles do.
    static func textStyle(forSize size: CGFloat) -> Font.TextStyle {
        switch size {
        case 40...: .largeTitle
        case 28...: .title
        case 20...: .title3
        default: .body
        }
    }

    // The most a sign or button is allowed to grow, so it never fills the whole page.
    static let maxGrowth: CGFloat = 1.6

    // Turns a Larger Text multiplier (1 at the normal size) into how much a sign or button behind the text may grow.
    static func grown(_ growth: CGFloat) -> CGFloat {
        min(max(growth, 1), maxGrowth)
    }
}
