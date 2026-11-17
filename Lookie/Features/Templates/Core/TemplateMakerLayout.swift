//
//  TemplateMakerLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// The frames of the "Buat Sendiri" wall: one big wide frame for the picture, and one that sits to the left when the right side holds the words to type.
nonisolated enum TemplateMakerLayout {
    static let centered = WallFrame(id: "big", center: [0, 1.74 + GalleryRoomLayout.eyeLift], scale: 2.5, shape: .landscape)
    // Where Figma hangs the frame of the photo step: 550.69 points wide, 68 points from the left edge and level with the middle of the screen, on a 1338-point wide frame turned into the 1561-point wall.
    static let beside: WallFrame = {
        let unit = FigmaWall.width / 1338
        let width = 550.69 * unit
        return WallFrame(id: "big",
                         center: [FigmaWall.wallX(figma: (68 + 550.69 / 2) * unit), FigmaWall.wallY(figma: FigmaWall.height / 2)],
                         scale: width * FigmaWall.metresPerPoint / GalleryRoomLayout.frameSize.x, shape: .landscape)
    }()
}
