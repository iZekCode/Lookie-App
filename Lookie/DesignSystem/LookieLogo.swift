//
//  LookieLogo.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/11/26.
//

import SwiftUI

// The app's name as a logo: six glossy pieces (L, two eyes, k, i with its beret, e), each a little tilted. `width` is the whole logo's width on screen.
struct LookieLogo: View {
    let width: CGFloat

    // One piece: the picture, its size and tilt, and the box it sits in. All in Figma points of the 2284-point wide logo.
    private struct Piece {
        let image: String
        let size: CGSize
        let degrees: Double
        let box: CGRect
    }

    private static let figmaWidth: CGFloat = 2284.116
    private static let figmaHeight: CGFloat = 604.5

    private static let pieces = [
        Piece(image: "lookieL", size: CGSize(width: 411.683, height: 547.583), degrees: -6,
              box: CGRect(x: 0, y: 0, width: 466.665, height: 587.616)),
        Piece(image: "lookieEyeLeft", size: CGSize(width: 379.146, height: 491.867), degrees: -2,
              box: CGRect(x: 404.56, y: 85.62, width: 396.081, height: 504.8)),
        Piece(image: "lookieEyeRight", size: CGSize(width: 371.177, height: 491.17), degrees: 3,
              box: CGRect(x: 740.42, y: 47.06, width: 396.374, height: 509.923)),
        Piece(image: "lookieK", size: CGSize(width: 430.292, height: 502.9), degrees: 5,
              box: CGRect(x: 1111.88, y: 29.27, width: 472.485, height: 538.489)),
        Piece(image: "lookieI", size: CGSize(width: 238.25, height: 536.852), degrees: -6,
              box: CGRect(x: 1584.2, y: 44.79, width: 293.061, height: 558.815)),
        Piece(image: "lookieE", size: CGSize(width: 404.667, height: 458.806), degrees: 4,
              box: CGRect(x: 1848.43, y: 84.91, width: 435.686, height: 485.916))
    ]

    var body: some View {
        let scale = width / Self.figmaWidth
        ZStack(alignment: .topLeading) {
            ForEach(Self.pieces.indices, id: \.self) { index in
                let piece = Self.pieces[index]
                Image(decorative: piece.image)
                    .resizable()
                    .frame(width: piece.size.width * scale, height: piece.size.height * scale)
                    .rotationEffect(.degrees(piece.degrees))
                    .position(x: piece.box.midX * scale, y: piece.box.midY * scale)
            }
        }
        .frame(width: width, height: Self.figmaHeight * scale, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lookie")
    }
}

#Preview {
    LookieLogo(width: 600)
        .padding(40)
        .background(.white)
}
