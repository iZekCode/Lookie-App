//
//  TemplateModeLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// The two tall frames on the "Pilih Mode" wall: a free canvas on the left, a picture to trace on the right.
nonisolated enum TemplateModeLayout {
    static let frames: [WallFrame] = [
        WallFrame(id: "free", center: [-1.6, 1.5], scale: 1.4, shape: .portrait),
        WallFrame(id: "template", center: [1.6, 1.5], scale: 1.4, shape: .portrait),
    ]
}
