//
//  DistanceHint.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// What to tell the child, and how full the ring is, for each answer of the distance check.
nonisolated struct DistanceHint: Equatable, Sendable {
    let symbol: String
    let text: String
    let progress: Double
    let isInBand: Bool

    init(_ state: DistanceGate.State) {
        switch state {
        case .noPerson:
            self.init(symbol: "person.fill.questionmark", text: "Posisikan dirimu di depan kamera", progress: 0, isInBand: false)
        case .tooFar:
            self.init(symbol: "arrow.down.right.and.arrow.up.left", text: "Mendekat sedikit", progress: 0, isInBand: false)
        case .tooClose:
            self.init(symbol: "arrow.up.left.and.arrow.down.right", text: "Menjauh sedikit", progress: 0, isInBand: false)
        case .offCenter:
            self.init(symbol: "arrow.left.and.right", text: "Geser ke tengah", progress: 0, isInBand: false)
        case .holding(let progress):
            self.init(symbol: "checkmark.circle.fill", text: "Bagus sekali, tahan sebentar ya",
                      progress: min(max(progress, 0), 1), isInBand: true)
        case .ready:
            self.init(symbol: "checkmark.circle.fill", text: "Bagus sekali, tahan sebentar ya", progress: 1, isInBand: true)
        }
    }

    private init(symbol: String, text: String, progress: Double, isInBand: Bool) {
        self.symbol = symbol
        self.text = text
        self.progress = progress
        self.isInBand = isInBand
    }
}
