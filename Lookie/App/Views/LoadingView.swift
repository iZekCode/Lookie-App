//
//  LoadingView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 22/11/26.
//

import SwiftUI

// The screen shown at launch while the rooms and models get ready: the Lookie logo, with a soft shadow and floating a little, in the middle of cream.
struct LoadingView: View {
    private static let figmaWidth: CGFloat = 1561
    private static let logoWidth: CGFloat = 560

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(red: 240 / 255, green: 230 / 255, blue: 210 / 255)
                LookieLogo(width: Self.logoWidth * proxy.size.width / Self.figmaWidth, lively: true)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview(traits: .landscapeLeft) {
    LoadingView()
}
