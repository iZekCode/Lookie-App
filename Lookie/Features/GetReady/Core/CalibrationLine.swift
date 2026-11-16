//
//  CalibrationLine.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

// One thing the calibration tells the child: the words on the note and the recorded clip in Resources/voice-command that says them.
nonisolated struct CalibrationLine: Equatable, Sendable {
    let text: String
    let clip: String
}
