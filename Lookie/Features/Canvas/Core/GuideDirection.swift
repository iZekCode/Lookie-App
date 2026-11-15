//
//  GuideDirection.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import simd

// One of the eight ways a hand or a line can go on the screen (y up), counter-clockwise from "right".
nonisolated enum GuideDirection: Int, CaseIterable, Sendable {
    case east, northEast, north, northWest, west, southWest, south, southEast

    // Climbing, falling, right or left: a next step in the same group is spoken as "keep going".
    enum Group: Sendable { case up, down, right, left }

    init(vector: SIMD2<Float>) {
        let step = Int((atan2(vector.y, vector.x) / (Float.pi / 4)).rounded())
        self = Self.allCases[((step % 8) + 8) % 8]
    }

    var group: Group {
        switch self {
        case .north, .northEast, .northWest: .up
        case .south, .southEast, .southWest: .down
        case .east: .right
        case .west: .left
        }
    }

    // The action word in the clip name: right and left slide, the rest climb or fall.
    var verb: String {
        switch group {
        case .up: "naik"
        case .down: "turun"
        case .right, .left: "geser"
        }
    }

    var tail: String {
        switch self {
        case .east, .northEast, .southEast: "ke-kanan"
        case .west, .northWest, .southWest: "ke-kiri"
        case .north: "ke-atas"
        case .south: "ke-bawah"
        }
    }
}
