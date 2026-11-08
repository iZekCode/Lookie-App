//
//  NoteTimbre.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Which instrument a character plays in the replay; the number is what the sound engine takes.
nonisolated enum NoteTimbre: Int, CaseIterable, Sendable {
    case bell, pluck, marimba, xylophone

    init(brush: CritterKind) {
        switch brush {
        case .butterfly: self = .bell
        case .ladybug: self = .pluck
        case .snail: self = .marimba
        case .frog: self = .xylophone
        }
    }
}
