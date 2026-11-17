//
//  ReviewWallLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// The one big frame the review page hangs on the wall; the painting's springy sheet lies over its paper.
nonisolated enum ReviewWallLayout {
    static let frame = WallFrame(id: "painting", center: [0, 1 + GalleryRoomLayout.eyeLift], scale: GalleryRoomLayout.referenceWallScale, shape: .landscape)
}
