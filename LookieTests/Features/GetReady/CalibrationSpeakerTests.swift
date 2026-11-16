//
//  CalibrationSpeakerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Testing
@testable import Lookie

struct CalibrationSpeakerTests {
    private func spoken(_ speaker: inout CalibrationSpeaker, _ clip: String?, at time: Double, speaking: Bool = false) -> String? {
        speaker.update(clip: clip, at: time, isSpeaking: speaking)
    }

    @Test func staysQuietWithoutALine() {
        var speaker = CalibrationSpeaker()
        #expect(spoken(&speaker, nil, at: 0) == nil)
        #expect(spoken(&speaker, nil, at: 5) == nil)
    }

    @Test func speaksANewLineOnceItHasStayedForAMoment() {
        var speaker = CalibrationSpeaker()
        #expect(spoken(&speaker, "maju-sedikit", at: 0) == nil)
        #expect(spoken(&speaker, "maju-sedikit", at: 0.2) == nil)
        #expect(spoken(&speaker, "maju-sedikit", at: 0.5) == "maju-sedikit")
    }

    @Test func doesNotRepeatTheSameLineStraightAway() {
        var speaker = CalibrationSpeaker()
        _ = spoken(&speaker, "maju-sedikit", at: 0)
        #expect(spoken(&speaker, "maju-sedikit", at: 0.5) == "maju-sedikit")
        #expect(spoken(&speaker, "maju-sedikit", at: 3) == nil)
        #expect(spoken(&speaker, "maju-sedikit", at: 9) == nil)
    }

    @Test func remindsAfterTenSecondsWhileTheLineStays() {
        var speaker = CalibrationSpeaker()
        _ = spoken(&speaker, "tangkap-hewannya", at: 0)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 0.5) == "tangkap-hewannya")
        #expect(spoken(&speaker, "tangkap-hewannya", at: 10.4) == nil)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 10.6) == "tangkap-hewannya")
    }

    @Test func aFlickeringLineIsNotSpoken() {
        var speaker = CalibrationSpeaker()
        var said: [String] = []
        for i in 0..<20 {
            let clip = i % 2 == 0 ? "maju-sedikit" : "mundur-sedikit"
            if let line = spoken(&speaker, clip, at: Double(i) * 0.1) { said.append(line) }
        }
        #expect(said.isEmpty)
    }

    @Test func waitsForTheVoiceToFinishAndNeverTalksOverIt() {
        var speaker = CalibrationSpeaker()
        _ = spoken(&speaker, "maju-sedikit", at: 0)
        #expect(spoken(&speaker, "maju-sedikit", at: 0.5) == "maju-sedikit")
        _ = spoken(&speaker, "tangkap-hewannya", at: 1)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 2, speaking: true) == nil)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 3, speaking: true) == nil)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 3.5) == "tangkap-hewannya")
    }

    @Test func speaksTheCurrentLineNotAnOldOneAfterWaiting() {
        var speaker = CalibrationSpeaker()
        _ = spoken(&speaker, "maju-sedikit", at: 0)
        _ = spoken(&speaker, "maju-sedikit", at: 0.5)
        _ = spoken(&speaker, "bagus-sekali-tahan-sebentar-ya", at: 1, speaking: true)
        _ = spoken(&speaker, "bagus-sekali-tahan-sebentar-ya", at: 2, speaking: true)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 3) == nil)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 3.5) == "tangkap-hewannya")
    }

    @Test func speaksAgainWhenALineComesBackAfterSilence() {
        var speaker = CalibrationSpeaker()
        _ = spoken(&speaker, "tangkap-hewannya", at: 0)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 0.5) == "tangkap-hewannya")
        _ = spoken(&speaker, nil, at: 1)
        _ = spoken(&speaker, "tangkap-hewannya", at: 3)
        #expect(spoken(&speaker, "tangkap-hewannya", at: 3.5) == "tangkap-hewannya")
    }
}
