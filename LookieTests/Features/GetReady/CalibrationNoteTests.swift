//
//  CalibrationNoteTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct CalibrationNoteTests {
    private let good = DistanceHint(.holding(progress: 0.2))
    private let close = DistanceHint(.tooClose)

    @Test func distanceComesFirstWhileFinding() {
        #expect(CalibrationNote.text(step: .finding, hint: close, allPartsSeen: false) == "Mundur sedikit")
        #expect(CalibrationNote.text(step: .finding, hint: close, allPartsSeen: true) == "Mundur sedikit")
    }

    @Test func gameStepsNeverShowTheFindingTexts() {
        let hints = [DistanceGate.State.noPerson, .tooClose, .tooFar, .offCenter, .holding(progress: 0.5), .ready].map(DistanceHint.init)
        for hint in hints {
            for seen in [true, false] {
                #expect(CalibrationNote.text(step: .catching, hint: hint, allPartsSeen: seen) == "Tangkap hewannya!")
                #expect(CalibrationNote.text(step: .filling, hint: hint, allPartsSeen: seen) == "Kepal tanganmu, isi embernya!")
                #expect(CalibrationNote.text(step: .releasing, hint: hint, allPartsSeen: seen) == "Buka tanganmu!")
            }
        }
    }

    @Test func inPlaceButHandsMissingAsksToRaiseThem() {
        #expect(CalibrationNote.text(step: .finding, hint: good, allPartsSeen: false) == CalibrationNote.raiseHands)
        #expect(CalibrationNote.text(step: .finding, hint: good, allPartsSeen: true) == good.text)
    }

    @Test func eachGameStepHasItsOwnWords() {
        #expect(CalibrationNote.text(step: .catching, hint: good, allPartsSeen: true) == "Tangkap hewannya!")
        #expect(CalibrationNote.text(step: .filling, hint: good, allPartsSeen: true) == "Kepal tanganmu, isi embernya!")
        #expect(CalibrationNote.text(step: .releasing, hint: good, allPartsSeen: true) == "Buka tanganmu!")
    }

    @Test func fillingAsksToCatchAgainWhileAnAnimalIsNotHeld() {
        #expect(CalibrationNote.text(step: .filling, hint: good, allPartsSeen: true, animalsHeld: false) == "Tangkap hewannya!")
        #expect(CalibrationNote.text(step: .filling, hint: good, allPartsSeen: true, animalsHeld: true) == "Kepal tanganmu, isi embernya!")
    }

    @Test func quietWhileOpeningAndCountingDown() {
        #expect(CalibrationNote.text(step: .opening, hint: good, allPartsSeen: true) == nil)
        #expect(CalibrationNote.text(step: .countdown(2), hint: good, allPartsSeen: true) == nil)
    }

    @Test func everyLineHasItsOwnRecordedClip() {
        let hints = [DistanceGate.State.noPerson, .tooClose, .tooFar, .offCenter, .holding(progress: 0.2)].map(DistanceHint.init)
        var clips: [String] = []
        for hint in hints { clips.append(CalibrationNote.line(step: .finding, hint: hint, allPartsSeen: true)!.clip) }
        clips.append(CalibrationNote.line(step: .finding, hint: good, allPartsSeen: false)!.clip)
        clips.append(CalibrationNote.line(step: .catching, hint: good, allPartsSeen: true)!.clip)
        clips.append(CalibrationNote.line(step: .filling, hint: good, allPartsSeen: true)!.clip)
        clips.append(CalibrationNote.line(step: .releasing, hint: good, allPartsSeen: true)!.clip)
        #expect(clips == ["posisikan-dirimu-depan-kamera", "mundur-sedikit", "maju-sedikit", "ketengah-sedikit-ya",
                          "bagus-sekali-tahan-sebentar-ya", "angkat-kedua-tanganmu", "tangkap-hewannya",
                          "kepal-tangan-dan-isi-ember", "buka-tanganmu"])
    }

    @Test func theLineAndTheTextAlwaysAgree() {
        let hints = [DistanceGate.State.noPerson, .tooClose, .holding(progress: 0.5)].map(DistanceHint.init)
        let steps: [CalibrationStep] = [.opening, .finding, .catching, .filling, .releasing, .countdown(2), .done]
        for hint in hints {
            for step in steps {
                #expect(CalibrationNote.line(step: step, hint: hint, allPartsSeen: false)?.text
                        == CalibrationNote.text(step: step, hint: hint, allPartsSeen: false))
            }
        }
    }

    @Test func everyClipIsInTheApp() {
        let hints = [DistanceGate.State.noPerson, .tooClose, .tooFar, .offCenter, .holding(progress: 0.2)].map(DistanceHint.init)
        var clips = hints.map(\.clip)
        clips += [CalibrationNote.raiseHandsClip, CalibrationNote.catchAnimalsClip, CalibrationNote.fillBucketClip, CalibrationNote.openHandsClip]
        #expect(Set(clips).count == 9)
        for clip in clips {
            let url = [nil, "voice-command"].lazy.compactMap { Bundle.main.url(forResource: clip, withExtension: "mp3", subdirectory: $0) }.first
            #expect(url != nil, "\(clip).mp3")
        }
    }
}
