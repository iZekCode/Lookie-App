//
//  CalibrationNote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The one short sentence on the note at the bottom of the screen; standing in the right place always comes first.
nonisolated enum CalibrationNote {
    static let raiseHands = "Angkat kedua tanganmu"
    static let catchAnimals = "Tangkap hewannya!"
    static let fillBucket = "Genggam untuk mengisi cat!"
    static let openHands = "Buka tanganmu!"

    static func text(step: CalibrationStep, hint: DistanceHint, allPartsSeen: Bool) -> String? {
        switch step {
        case .finding:
            if hint.isInBand && !allPartsSeen { return raiseHands }
            return hint.text
        case .catching:
            return hint.isInBand ? catchAnimals : hint.text
        case .filling:
            return hint.isInBand ? fillBucket : hint.text
        case .releasing:
            return hint.isInBand ? openHands : hint.text
        case .opening, .countdown, .done:
            return nil
        }
    }
}
