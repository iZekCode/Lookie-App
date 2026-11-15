//
//  HallDetail.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// How sharp a hung painting is: the ones near the camera are full size, a few farther get a small picture, the rest stay blank.
nonisolated enum HallDetail: Int, Comparable, Sendable {
    case none, thumbnail, full

    static let fullReach = 1
    static let thumbnailReach = 4

    static func < (lhs: HallDetail, rhs: HallDetail) -> Bool { lhs.rawValue < rhs.rawValue }

    static func wanted(index: Int, focused: Int) -> HallDetail {
        let distance = abs(index - focused)
        if distance <= fullReach { return .full }
        return distance <= thumbnailReach ? .thumbnail : .none
    }
}
