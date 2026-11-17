//
//  ReportColors.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// The colours and the text style of the new report design from Figma: a cream page, white cards, blue for the left hand and orange for the right.
enum ReportColors {
    static let page = rgb(255, 250, 241)
    static let ink = Color.black
    static let gray = rgb(107, 114, 128)
    static let line = rgb(232, 232, 228)
    static let blue = rgb(66, 133, 224)
    static let blueText = rgb(47, 94, 158)
    static let blueSoft = rgb(232, 243, 253)
    static let blueEdge = rgb(190, 219, 245)
    static let blueButton = rgb(187, 221, 248)
    static let orange = rgb(240, 167, 56)
    static let orangeText = rgb(122, 80, 24)
    static let orangeSoft = rgb(255, 243, 222)
    static let orangeEdge = rgb(245, 217, 160)
    static let picture = rgb(230, 231, 226)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        Font.system(size: size, weight: weight)
    }

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
}
