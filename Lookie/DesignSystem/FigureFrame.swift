//
//  FigureFrame.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// A light wooden picture frame of the given width with a white card inside; what you put in fills the card and is cut at its edge.
struct FigureFrame<Picture: View>: View {
    let width: CGFloat
    @ViewBuilder let picture: () -> Picture

    var height: CGFloat { width * FigureFrameShape.aspect }

    var body: some View {
        let area = FigureFrameShape.pictureArea
        ZStack(alignment: .topLeading) {
            Image("galleryFrame")
                .resizable()
                .frame(width: width, height: height)
            ZStack {
                Color.white
                picture()
            }
            .frame(width: width * area.width, height: height * area.height)
            .clipped()
            .offset(x: width * area.minX, y: height * area.minY)
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }
}

#Preview {
    FigureFrame(width: 451) {
        Color.pink.opacity(0.4)
    }
    .padding()
    .background(.orange)
}
