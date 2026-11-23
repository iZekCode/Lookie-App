//
//  ReportColors.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// The colours and the text style of the new report design from Figma: a cream page, white cards, blue for the left hand and orange for the right.
enum ReportColors {
    static let page = rgb(251, 246, 238)
    static let pageOverall = rgb(255, 252, 245)
    static let ink = rgb(41, 44, 41)
    static let navy = rgb(38, 51, 64)
    static let gray = rgb(96, 101, 94)
    static let slate = rgb(99, 113, 125)
    static let line = rgb(220, 229, 236)
    static let blue = rgb(41, 143, 224)
    static let blueText = rgb(23, 104, 165)
    static let blueSoft = rgb(239, 247, 254)
    static let blueEdge = rgb(168, 208, 240)
    static let blueButton = rgb(171, 218, 255)
    static let blueButtonText = rgb(7, 55, 85)
    static let orange = rgb(249, 164, 36)
    static let orangeText = rgb(138, 85, 8)
    static let orangeSoft = rgb(255, 245, 226)
    static let orangeTile = rgb(255, 242, 216)
    static let orangeEdge = rgb(237, 198, 127)
    static let picture = rgb(231, 233, 227)
    static let pictureEdge = rgb(216, 220, 211)
    static let shadow = rgb(91, 70, 50)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        ReportFonts.font(size, weight)
    }

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
}
