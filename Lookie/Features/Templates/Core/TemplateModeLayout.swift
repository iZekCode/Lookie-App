//
//  TemplateModeLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// The two tall frames on the "Pilih Mode" wall, where the old wooden slices were: a free canvas on the left (592 by 744 Figma points) and a picture to trace on the right (585 by 735), as tall as the slices were.
nonisolated enum TemplateModeLayout {
    static let frames: [WallFrame] = [
        frame("free", left: 139, top: 269, height: 744, width: 592),
        frame("template", left: 837, top: 270, height: 735, width: 585),
    ]

    private static func frame(_ id: String, left: Float, top: Float, height: Float, width: Float) -> WallFrame {
        let scale = height * FigmaWall.metresPerPoint / GalleryRoomLayout.frameSize.x
        return WallFrame(id: id, center: [FigmaWall.wallX(figma: left + width / 2), FigmaWall.wallY(figma: top + height / 2)],
                         scale: scale, shape: .portrait)
    }
}
