//
//  WallBackdrop.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The wooden plank wall with its dark floor, stretched over a screen of the given size; the same wall the gallery hangs its frames on. A page that scrolls leaves the floor out, so its words never sit on dark brown; `dim` lays a black veil over it so the page on top stands out.
struct WallBackdrop: View {
    let size: CGSize
    var showsFloor = true
    var dim: Double = 0

    // The floor is 157 of the 1090 points of the Figma wall.
    private var floorHeight: CGFloat { size.height * 157 / 1090 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(decorative: "galleryWall")
                .resizable()
                .frame(width: size.width, height: size.height)
            if showsFloor {
                Image(decorative: "galleryFloor")
                    .resizable()
                    .frame(width: size.width, height: floorHeight)
                    .offset(y: size.height - floorHeight)
            }
        }
        .overlay(Color.black.opacity(dim))
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}

#Preview(traits: .landscapeLeft) {
    GeometryReader { proxy in
        WallBackdrop(size: proxy.size)
    }
    .ignoresSafeArea()
}
