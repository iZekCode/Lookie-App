//
//  Pitch.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Note numbers turned into pitches, and the scales the sound effects pick their notes from.
nonisolated enum Pitch {
    static let blipScale: [Float] = [79, 81, 84, 86, 88, 91, 93, 96, 98, 100]
    // C major pentatonic over two octaves: every note fits every other, and the silly tune is in C.
    static let noteScale: [Float] = [72, 74, 76, 79, 81, 84, 86, 88, 91, 93]

    static func hz(_ midi: Float) -> Float { 440 * pow(2, (midi - 69) / 12) }
}
