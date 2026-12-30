//
//  CalibrationPick.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

// Chooses which two animals come to play in calibration: two different ones from the four that carry paint, so never the frog.
nonisolated enum CalibrationPick {
    static func kinds(using generator: inout some RandomNumberGenerator) -> [CritterKind] {
        Array(CritterKind.painters.shuffled(using: &generator).prefix(2))
    }
}
