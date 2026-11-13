//
//  GuideClip.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation

// Every thing the guide can say, and the recorded clip in Resources/voice-command that says it.
nonisolated enum GuideClip: Equatable, Sendable {
    // Telling the child what to do
    case goal
    case raiseHand(GuideSide)
    case aimAtStart
    case makeFist
    // Which hand a direction is for, said just before the direction
    case hand(GuideSide)
    case move(GuideDirection, little: Bool, again: Bool)
    // Cheering, each one tied to something that really happened on the line
    case praise
    case partDone
    case nextPart
    case almostDone
    case finished
    case finishedCheer

    var fileName: String {
        switch self {
        case .goal: "yuk-ikuti-garis-putus-putusnya"
        case .raiseHand(let side): "angkat-tangan-\(side.word)"
        case .aimAtStart: "arahkan-ke-titik-awal"
        case .makeFist: "genggam-tanganmu"
        case .hand(let side): "tangan-\(side.word)"
        case .praise: "bagus-terus-ikuti"
        case .partDone: "hebat"
        case .nextPart: "bagian-berikutnya"
        case .almostDone: "sedikit-lagi"
        case .finished: "hore-hebat-sekali"
        case .finishedCheer: "kamu-berhasil"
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

// Clips to play one after the other, panned toward the side of the hand they are about (0 when about neither or about one hand only).
nonisolated struct GuideCue: Equatable, Sendable {
    let clips: [GuideClip]
    let pan: Float

    init(clips: [GuideClip], pan: Float = 0) {
        self.clips = clips
        self.pan = pan
    }

    // The clip that carries the meaning; a hand name in front of it is only there to say who it is for.
    var clip: GuideClip {
        clips.first { if case .hand = $0 { false } else { true } } ?? clips[0]
    }

    // The hand the cue names, if it names one.
    var namedSide: GuideSide? {
        for clip in clips {
            if case .hand(let side) = clip { return side }
            if case .raiseHand(let side) = clip { return side }
        }
        return nil
    }
}
