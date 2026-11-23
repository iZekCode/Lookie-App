//
//  LoadingView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 22/11/26.
//

import SwiftUI

// The screen shown at launch while the rooms and models get ready: the Lookie logo in the middle of light blue.
struct LoadingView: View {
    private static let figmaWidth: CGFloat = 1561
    private static let logoWidth: CGFloat = 560

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(red: 104 / 255, green: 172 / 255, blue: 232 / 255)
                LookieLogo(width: Self.logoWidth * proxy.size.width / Self.figmaWidth)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview(traits: .landscapeLeft) {
    LoadingView()
}
