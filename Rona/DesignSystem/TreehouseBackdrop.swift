//
//  TreehouseBackdrop.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The treehouse room filling the screen, with a dark veil and an optional soft blur so the page on top stands out.
struct TreehouseBackdrop: View {
    var blur: CGFloat = 0
    var dim: Double = 0.5

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Image("treehouseDisplay")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .blur(radius: blur)
                    .clipped()
                Color.black.opacity(dim)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview(traits: .landscapeLeft) {
    TreehouseBackdrop(blur: 2, dim: 0.4)
}
