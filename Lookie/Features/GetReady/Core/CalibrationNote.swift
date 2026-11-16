//
//  CalibrationNote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The one short sentence on the note at the top of the screen: while the iPad looks for the child it is about standing in place, and once the animals appear it is only about the game.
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
            return catchAnimals
        case .filling:
            return fillBucket
        case .releasing:
            return openHands
        case .opening, .countdown, .done:
            return nil
        }
    }
}
