//
//  CalibrationNote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The one short sentence on the note at the top of the screen: while the iPad looks for the child it is about where they are (sitting or standing), and once the animals appear it is only about the game.
nonisolated enum CalibrationNote {
    static let raiseHands = "Angkat kedua tanganmu"
    static let catchAnimals = "Tangkap hewannya!"
    static let fillBucket = "Kepal tanganmu, isi embernya!"
    static let openHands = "Buka tanganmu!"
    static let raiseHandsClip = "angkat-kedua-tanganmu"
    static let catchAnimalsClip = "tangkap-hewannya"
    static let fillBucketClip = "kepal-tangan-dan-isi-ember"
    static let openHandsClip = "buka-tanganmu"

    static func text(step: CalibrationStep, hint: DistanceHint, allPartsSeen: Bool, animalsHeld: Bool = true) -> String? {
        line(step: step, hint: hint, allPartsSeen: allPartsSeen, animalsHeld: animalsHeld)?.text
    }

    // The words and the clip for this moment. `animalsHeld` is false while a hand has let an animal go, so the note asks to catch it again.
    static func line(step: CalibrationStep, hint: DistanceHint, allPartsSeen: Bool, animalsHeld: Bool = true) -> CalibrationLine? {
        switch step {
        case .finding:
            if hint.isInBand && !allPartsSeen { return CalibrationLine(text: raiseHands, clip: raiseHandsClip) }
            return CalibrationLine(text: hint.text, clip: hint.clip)
        case .catching:
            return CalibrationLine(text: catchAnimals, clip: catchAnimalsClip)
        case .filling:
            return animalsHeld ? CalibrationLine(text: fillBucket, clip: fillBucketClip)
                               : CalibrationLine(text: catchAnimals, clip: catchAnimalsClip)
        case .releasing:
            return CalibrationLine(text: openHands, clip: openHandsClip)
        case .opening, .countdown, .done:
            return nil
        }
    }
}
