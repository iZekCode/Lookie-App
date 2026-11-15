//
//  GrooveTuneTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct GrooveTuneTests {
    private static let rate: Float = 48_000

    @Test func theKickLandsOnTheBeat() {
        let bank = VoiceBank(sampleRate: Self.rate)
        GrooveTune.playStep(.groove, step: 0, bar: 0, energy: 0, offset: 0, into: bank)
        #expect(bank.activeCount > 0)
    }

    @Test func everyStepOfEveryBarStaysWithinThePool() {
        for tune in [Tune.groove, .silly] {
            for bar in 0..<8 {
                for step in 0..<16 {
                    let bank = VoiceBank(sampleRate: Self.rate)
                    GrooveTune.playStep(tune, step: step, bar: bar, energy: 1, offset: 0, into: bank)
                    #expect(bank.activeCount <= VoiceBank.voiceCount)
                }
            }
        }
    }

    @Test func sillyTuneSoundsDifferentFromTheGroove() {
        func render(_ tune: Tune) -> [Float] {
            let synth = GrooveSynth(sampleRate: Self.rate)
            return synth.renderOffline(frames: Int(Self.rate * 3), tune: tune).left
        }
        #expect(render(.groove) != render(.silly))
    }

    @Test func scoreHasEightBarsOfSixteenSteps() {
        #expect(GrooveScore.melody.count == 8 && GrooveScore.melody.allSatisfy { $0.count == 16 })
        #expect(GrooveScore.sillyMelody.count == 8 && GrooveScore.sillyMelody.allSatisfy { $0.count == 16 })
        #expect(GrooveScore.roots.count == 4 && GrooveScore.triads.count == 4)
        #expect(GrooveScore.sillyRoots.count == 4 && GrooveScore.sillyTriads.count == 4)
    }
}
