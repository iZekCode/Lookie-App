//
//  GuideSide.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

// Which of the child's hands the guide is talking to; hand slot 0 is the left one on the screen and slot 1 the right one.
nonisolated enum GuideSide: Sendable {
    case left, right

    init(slot: Int) {
        self = slot == 0 ? .left : .right
    }

    var word: String {
        switch self {
        case .left: "kiri"
        case .right: "kanan"
        }
    }
}
