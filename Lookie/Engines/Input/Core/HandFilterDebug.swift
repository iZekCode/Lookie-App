//
//  HandFilterDebug.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

// What the hand filter decided in one picture, drawn on the calibration page so a grown-up can compare the ways of filtering.
nonisolated struct HandFilterDebug: Sendable {
    var mode: HandFilterMode
    var locked: Bool
    var dropped: [HandObservation]
    var childCenter: SIMD2<Float>?
    var childMask: PeopleMask?
}
