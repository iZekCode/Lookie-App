//
//  GuideClip.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation

// Every thing the guide can say, and the recorded clip in Resources/voice-command that says it.
nonisolated enum GuideClip: Equatable, Sendable {
    case start
    case move(GuideDirection, little: Bool, again: Bool)
    case praise(Int)
    case almostDone
    case lineDone
    case nextPart
    case finished

    var fileName: String {
        switch self {
        case .start: "yuk-mulai-dari-sini"
        case .praise(let count): count % 2 == 0 ? "bagus" : "hebat"
        case .almostDone: "hampir-selesai"
        case .lineDone: "garisnya-sudah-selesai"
        case .nextPart: "bagian-berikutnya"
        case .finished: "hore-hebat-sekali"
        case .move(let direction, let little, let again): Self.moveName(direction, little: little, again: again)
        }
    }

    // The recorded clips have no "keep going a little" for each diagonal, so those share one clip per climb or fall.
    private static func moveName(_ direction: GuideDirection, little: Bool, again: Bool) -> String {
        let verb = direction.verb, tail = direction.tail
        switch (little, again) {
        case (false, false): return "\(verb)-\(tail)"
        case (true, false): return "\(verb)-sedikit-\(tail)"
        case (false, true): return "terus-\(verb)-\(tail)-lagi"
        case (true, true):
            switch direction.group {
            case .up, .down: return "terus-\(verb)-sedikit-lagi"
            case .right, .left: return "terus-\(verb)-sedikit-\(tail)-lagi"
            }
        }
    }
}

// A clip to play now, panned toward the side of the hand it is about (0 when it is about neither or about one hand only).
nonisolated struct GuideCue: Equatable, Sendable {
    let clip: GuideClip
    let pan: Float
}
