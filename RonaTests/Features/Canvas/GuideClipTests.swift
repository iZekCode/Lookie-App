//
//  GuideClipTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import Foundation
import Testing
@testable import Rona

struct GuideClipTests {
    private let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Rona/Resources/voice-command")

    private var everyClip: [GuideClip] {
        var clips: [GuideClip] = [.start, .almostDone, .lineDone, .nextPart, .finished, .praise(0), .praise(1)]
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

    @Test func praiseTakesTurns() {
        #expect(GuideClip.praise(0).fileName != GuideClip.praise(1).fileName)
        #expect(GuideClip.praise(2).fileName == GuideClip.praise(0).fileName)
    }

    @Test func everyClipHasARecordingInTheVoiceFolder() throws {
        let files = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path))
        for clip in everyClip {
            #expect(files.contains(clip.fileName + ".mp3"), "no recording for \(clip.fileName)")
        }
    }
}
