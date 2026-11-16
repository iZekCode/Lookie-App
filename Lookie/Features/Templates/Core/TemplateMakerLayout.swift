//
//  TemplateMakerLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// The frames of the "Buat Sendiri" wall: three tall frames to choose where the picture comes from, one big wide frame for the picture, and one that sits to the left when the right side holds the words to type.
nonisolated enum TemplateMakerLayout {
    static let sources: [WallFrame] = [
        WallFrame(id: "photo", center: [-2.3, 1.5 + GalleryRoomLayout.eyeLift], scale: 1.2, shape: .portrait),
        WallFrame(id: "camera", center: [0, 1.5 + GalleryRoomLayout.eyeLift], scale: 1.2, shape: .portrait),
        WallFrame(id: "idea", center: [2.3, 1.5 + GalleryRoomLayout.eyeLift], scale: 1.2, shape: .portrait),
    ]
    static let centered = WallFrame(id: "big", center: [0, 1.55 + GalleryRoomLayout.eyeLift], scale: 2.0, shape: .landscape)
    static let beside = WallFrame(id: "big", center: [-1.2, 1.7 + GalleryRoomLayout.eyeLift], scale: 1.6, shape: .landscape)
}
