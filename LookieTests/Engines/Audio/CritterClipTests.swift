//
//  CritterClipTests.swift
//  LookieTests
//
//  Created by Rizki Laeli on 16/11/26.
//

import AVFoundation
import Testing
@testable import Lookie

struct CritterClipTests {
    @Test func everyClipIsInTheAppAndIsLongEnoughForItsPlayTime() throws {
        for clip in CritterClip.allCases {
            let url = try #require(Bundle.main.url(forResource: clip.fileName, withExtension: "mp3"), "\(clip) is in the app")
            let file = try AVAudioFile(forReading: url)
            let length = Float(Double(file.length) / file.processingFormat.sampleRate)
            #expect(clip.seconds <= length + 0.05, "\(clip) is not longer than the recording")
        }
    }

    @Test func theFrogSoundsLikeNoOther() {
        for tool in PaintTool.allCases where tool != .frog {
            #expect(CritterClip.baseRate(for: tool) != CritterClip.baseRate(for: .frog))
        }
    }

    @Test func everyAnimalHasAHelloAndAPullVoiceAndAPositiveBaseRate() {
        for tool in PaintTool.allCases {
            #expect(CritterClip.hello(for: tool).seconds > 0)
            #expect(CritterClip.pull(for: tool).seconds > 0)
            #expect(CritterClip.baseRate(for: tool) > 0)
        }
    }
}
