//
//  Theme.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

// The app's colours and sizes for the treehouse garden look, made for iPad.
enum Theme {
    static let ink = Color(red: 0.25, green: 0.2, blue: 0.35)

    static let leaf = Color(red: 0.88, green: 0.97, blue: 0.84)
    static let sunlight = Color(red: 1, green: 0.96, blue: 0.86)

    static let paint = Color.pink
    static let gallery = Color.orange
    static let report = Color.indigo

    static let titleGradient = LinearGradient(
        colors: [Color(red: 1, green: 0.45, blue: 0.3),
                 Color(red: 0.95, green: 0.35, blue: 0.65),
                 Color(red: 0.4, green: 0.55, blue: 1)],
        startPoint: .leading, endPoint: .trailing)

    // The milky white that tints the liquid glass buttons.
    static let glassTint = Color.white

    // The brown the hand-written text is painted in on the cream wooden signs.
    static let signInk = Color(red: 0.325, green: 0.165, blue: 0.075)

    // The five text sizes of the font design system, in Figma points; multiply by the page scale to use them.
    enum FontSize {
        static let display: CGFloat = 64
        static let title: CGFloat = 52
        static let body: CGFloat = 34
        static let label: CGFloat = 22
        static let caption: CGFloat = 16
    }

    static let bigRadius: CGFloat = 38

    static let minTap: CGFloat = 84

    // The hand-written font used on the wooden signs; it follows the Larger Text setting, and is loaded from the app bundle the first time it is asked for.
    static func signFont(size: CGFloat) -> Font {
        _ = signFontLoaded
        return .custom("Schoolbell-Regular", size: size, relativeTo: textStyle(forSize: size))
    }

    private static let signFontLoaded: Void = {
        guard let url = Bundle.main.url(forResource: "Schoolbell-Regular", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()
}

extension View {
    // Hides the status bar and home bar, since every page fills the screen.
    func immersive() -> some View {
        statusBarHidden().persistentSystemOverlays(.hidden)
    }
}
