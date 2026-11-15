//
//  ReportFont.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The report's text: the hand-written Schoolbell font the rest of the app uses, in the given size.
enum ReportFont {
    static func make(_ size: CGFloat) -> Font {
        Theme.signFont(size: size)
    }
}
