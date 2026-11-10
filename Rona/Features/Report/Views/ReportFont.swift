//
//  ReportFont.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI
import UIKit

// The report's text: Plus Jakarta Sans when its font files are in the app, the system font until then.
enum ReportFont {
    static func make(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name = "PlusJakartaSans-" + style(of: weight)
        if UIFont(name: name, size: size) != nil { return .custom(name, fixedSize: size) }
        return .system(size: size, weight: weight)
    }

    private static func style(of weight: Font.Weight) -> String {
        switch weight {
        case .bold, .heavy, .black: "Bold"
        case .semibold: "SemiBold"
        case .medium: "Medium"
        default: "Regular"
        }
    }
}
