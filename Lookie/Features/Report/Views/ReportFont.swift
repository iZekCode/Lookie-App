//
//  ReportFont.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import CoreText
import SwiftUI

// The report's own letters, Plus Jakarta Sans from the Figma design; it grows with the Larger Text setting like the rest of the app.
private struct ReportFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight

    init(size: CGFloat, weight: Font.Weight) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: Theme.textStyle(forSize: size))
        self.weight = weight
    }

    func body(content: Content) -> some View {
        _ = Self.registered
        return content.font(.custom("Plus Jakarta Sans", size: size).weight(weight))
    }

    private static let registered: Void = {
        guard let url = Bundle.main.url(forResource: "PlusJakartaSans", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()
}

extension View {
    func reportFont(size: CGFloat, weight: Font.Weight = .regular) -> some View {
        modifier(ReportFont(size: size, weight: weight))
    }
}
