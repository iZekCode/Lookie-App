//
//  ReplayNote.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// One sound of the replay, placed on the tune's sixteenth-note grid.
nonisolated struct ReplayNote: Equatable, Sendable {
    nonisolated enum Voice: Equatable, Sendable {
        case note(NoteTimbre)
        case poof
    }

    var time: Double
    var pitch: Float
    var pan: Float
    var voice: Voice
}
