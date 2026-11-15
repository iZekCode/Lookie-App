//
//  OutlineProgress.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import simd

// Ties each dash of the dotted picture to the spot on the guide's route it sits on, so a dash can light up once the paint has covered that spot.
nonisolated struct OutlineProgress: Sendable {
    private let spots: [Int?]

    // `dashes` are the pieces drawn on the canvas; the ones that are not a piece of a line (the eyes) never light up.
    init(dashes: [[SIMD2<Float>]], route: GuideRoute) {
        spots = dashes.map { dash in
            guard dash.count > 1 else { return nil }
            let middle = dash.reduce(.zero, +) / Float(dash.count)
            guard let near = route.nearest(to: middle), near.distance < GuideRoute.spacing * 2 else { return nil }
            return near.index
        }
    }

    // One flag per dash: true once the paint has covered it.
    func done(covered: [Bool]) -> [Bool] {
        spots.map { spot in spot.map { covered[$0] } ?? false }
    }
}
