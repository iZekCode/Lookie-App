//
//  GuideClipTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct GuideClipTests {
    private var everyClip: [GuideClip] {
        var clips: [GuideClip] = [.goal, .aimAtStart, .makeFist, .praise, .partDone, .nextPart, .almostDone, .finished, .finishedCheer]
        for side in [GuideSide.left, .right] { clips += [.raiseHand(side), .hand(side)] }
        for direction in GuideDirection.allCases {
            for little in [false, true] {
                for again in [false, true] { clips.append(.move(direction, little: little, again: again)) }
            }
        }
        return clips
    }

    @Test func moveClipsAreNamedFromTheirWords() {
        #expect(GuideClip.move(.east, little: false, again: false).fileName == "geser-ke-kanan")
        #expect(GuideClip.move(.northWest, little: false, again: false).fileName == "naik-ke-kiri")
        #expect(GuideClip.move(.south, little: true, again: false).fileName == "turun-sedikit-ke-bawah")
        #expect(GuideClip.move(.southEast, little: false, again: true).fileName == "terus-turun-ke-kanan-lagi")
        #expect(GuideClip.move(.west, little: true, again: true).fileName == "terus-geser-sedikit-ke-kiri-lagi")
        #expect(GuideClip.move(.northEast, little: true, again: true).fileName == "terus-naik-sedikit-lagi")
        #expect(GuideClip.move(.south, little: true, again: true).fileName == "terus-turun-sedikit-lagi")
    }

    @Test func handClipsNameTheSide() {
        #expect(GuideClip.hand(.right).fileName == "tangan-kanan")
        #expect(GuideClip.hand(.left).fileName == "tangan-kiri")
        #expect(GuideClip.raiseHand(.right).fileName == "angkat-tangan-kanan")
        #expect(GuideClip.raiseHand(.left).fileName == "angkat-tangan-kiri")
    }

    @Test func slotZeroIsTheLeftHand() {
        #expect(GuideSide(slot: 0) == .left)
        #expect(GuideSide(slot: 1) == .right)
    }

    @Test func aCueIsKnownByItsMainClipNotByTheHandNameInFront() {
        let cue = GuideCue(clips: [.hand(.left), .move(.east, little: false, again: false)])
        #expect(cue.clip == .move(.east, little: false, again: false))
        #expect(cue.namedSide == .left)
        #expect(GuideCue(clips: [.praise]).namedSide == nil)
    }

    // Looks in the app itself, as the player does, so it also works on Xcode Cloud where the source files are missing.
    @Test func everyClipHasARecordingInTheApp() {
        for clip in everyClip {
            let url = [nil, "voice-command"].lazy
                .compactMap { Bundle.main.url(forResource: clip.fileName, withExtension: "mp3", subdirectory: $0) }.first
            #expect(url != nil, "no recording for \(clip.fileName)")
        }
    }
}
