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
    // The recorded clip in Resources/voice-command that says the text.
    let clip: String

    init(_ state: DistanceGate.State) {
        switch state {
        case .noPerson:
            self.init(symbol: "person.fill.questionmark", text: "Posisikan dirimu di depan kamera", progress: 0, isInBand: false, clip: "posisikan-dirimu-depan-kamera")
        case .tooFar:
            self.init(symbol: "arrow.down.right.and.arrow.up.left", text: "Maju sedikit", progress: 0, isInBand: false, clip: "maju-sedikit")
        case .tooClose:
            self.init(symbol: "arrow.up.left.and.arrow.down.right", text: "Mundur sedikit", progress: 0, isInBand: false, clip: "mundur-sedikit")
        case .offCenter:
            self.init(symbol: "arrow.left.and.right", text: "Ke tengah sedikit ya", progress: 0, isInBand: false, clip: "ketengah-sedikit-ya")
        case .holding(let progress):
            self.init(symbol: "checkmark.circle.fill", text: "Bagus sekali, tahan sebentar ya",
                      progress: min(max(progress, 0), 1), isInBand: true,
                      clip: "bagus-sekali-tahan-sebentar-ya")
        case .ready:
            self.init(symbol: "checkmark.circle.fill", text: "Bagus sekali, tahan sebentar ya", progress: 1, isInBand: true,
                      clip: "bagus-sekali-tahan-sebentar-ya")
        }
    }

    private init(symbol: String, text: String, progress: Double, isInBand: Bool, clip: String) {
        self.symbol = symbol
        self.text = text
        self.progress = progress
        self.isInBand = isInBand
        self.clip = clip
    }
}
