//
//  CritterVoiceCommand.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

// One order for a hand's recorded animal voice: start a clip, steer the clip that is playing (faster hand, faster and higher voice), or fade it away.
nonisolated struct CritterVoiceCommand: Equatable, Sendable {
    enum Action: Equatable, Sendable {
        case start(CritterClip)
        case steer
        case fadeOut
    }

    var slot: Int
    var action: Action
    var rate: Float = 1
    var volume: Float = 1
    var pan: Float = 0
}
