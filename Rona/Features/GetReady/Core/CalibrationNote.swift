//
//  CalibrationNote.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation

// The one short sentence on the note at the bottom of the screen; standing in the right place always comes first.
nonisolated enum CalibrationNote {
    static let raiseHands = "Angkat kedua tanganmu"
    static let catchBrushes = "Tangkap kuasnya!"
    static let squeezeBrushes = "Genggam kuasnya!"

    static func text(step: CalibrationStep, hint: DistanceHint, allPartsSeen: Bool) -> String? {
        switch step {
        case .finding:
            if hint.isInBand && !allPartsSeen { return raiseHands }
            return hint.text
        case .catching:
            return hint.isInBand ? catchBrushes : hint.text
        case .squeezing:
            return hint.isInBand ? squeezeBrushes : hint.text
        case .setup, .opening, .countdown, .done:
            return nil
        }
    }
}
