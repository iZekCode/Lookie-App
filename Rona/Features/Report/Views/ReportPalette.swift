//
//  ReportPalette.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The colours of the report page, taken from the Figma design.
enum ReportPalette {
    static let background = rgb(255, 248, 238)
    static let green = rgb(57, 107, 68)
    static let lime = rgb(205, 236, 66)
    static let gray = rgb(109, 109, 109)
    static let border = rgb(213, 213, 213)
    static let chosen = rgb(65, 195, 92).opacity(0.3)
    static let tileTop = rgb(189, 196, 86)
    static let tileBottom = rgb(67, 123, 79)
    static let rightHand = rgb(0, 183, 255)
    static let leftHand = rgb(255, 0, 0)
    static let heatmapBoth = rgb(46, 160, 67)
    static let heatmapLeft = rgb(26, 115, 232)
    static let heatmapRight = rgb(255, 140, 0)

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
}
