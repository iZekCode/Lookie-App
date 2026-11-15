//
//  CalibrationBrush.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation
import simd

// One brush buddy waiting beside the child: it floats at home until a hand catches it, then rides on that hand.
nonisolated struct CalibrationBrush: Equatable, Sendable {
    var home: SIMD2<Float>
    var position: SIMD2<Float>
    var isHeld = false
    var isSqueezed = false
    var lastSeen: TimeInterval = 0
    var fistFrames = 0

    init(home: SIMD2<Float>) {
        self.home = home
        self.position = home
    }

    mutating func drop() {
        isHeld = false
        position = home
        fistFrames = 0
    }
}
