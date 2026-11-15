//
//  VoiceBankTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct VoiceBankTests {
    private static let rate: Float = 48_000

    private func mix(_ bank: VoiceBank, frames: Int) -> (left: [Float], right: [Float]) {
        var left = [Float](repeating: 0, count: frames)
        var right = [Float](repeating: 0, count: frames)
        left.withUnsafeMutableBufferPointer { l in
            right.withUnsafeMutableBufferPointer { r in
                bank.mix(frameCount: frames, left: l.baseAddress!, right: r.baseAddress!)
            }
        }
        return (left, right)
    }

    @Test func emptyBankIsSilent() {
        let bank = VoiceBank(sampleRate: Self.rate)
        let audio = mix(bank, frames: 480)
        #expect(audio.left.allSatisfy { $0 == 0 } && audio.right.allSatisfy { $0 == 0 })
    }

    @Test func aStartedVoiceSoundsThenFades() {
        let bank = VoiceBank(sampleRate: Self.rate)
        bank.start(.sine, 440, peak: 0.5, decay: 0.1, at: 0)
        #expect(bank.activeCount == 1)
        let first = mix(bank, frames: 4_800)
        #expect(first.left.map(abs).max() ?? 0 > 0.1)
        _ = mix(bank, frames: 48_000)
        #expect(bank.activeCount == 0)
    }

    @Test func aDelayedVoiceWaitsForItsTime() {
        let bank = VoiceBank(sampleRate: Self.rate)
        bank.start(.sine, 440, peak: 0.5, decay: 0.1, at: 1_000)
        let audio = mix(bank, frames: 2_000)
        #expect(audio.left[..<1_000].allSatisfy { $0 == 0 })
        #expect(audio.left[1_000...].contains { $0 != 0 })
    }

    @Test func aDelayLongerThanTheBlockCarriesOver() {
        let bank = VoiceBank(sampleRate: Self.rate)
        bank.start(.sine, 440, peak: 0.5, decay: 0.1, at: 700)
        let first = mix(bank, frames: 500)
        #expect(first.left.allSatisfy { $0 == 0 })
        let second = mix(bank, frames: 500)
        #expect(second.left[..<200].allSatisfy { $0 == 0 })
        #expect(second.left[200...].contains { $0 != 0 })
    }

    @Test func panSendsTheVoiceToOneSide() {
        let bank = VoiceBank(sampleRate: Self.rate)
        bank.start(.sine, 440, peak: 0.5, decay: 0.1, at: 0, pan: -1)
        let audio = mix(bank, frames: 2_400)
        #expect(audio.left.map(abs).max() ?? 0 > 0.1)
        #expect(audio.right.map(abs).max() ?? 0 < 0.001)
    }

    @Test func everyWaveMakesFiniteSound() {
        for wave: Wave in [.sine, .triangle, .square, .fm, .noise] {
            let bank = VoiceBank(sampleRate: Self.rate)
            bank.start(wave, 440, peak: 0.5, decay: 0.2, at: 0, fm: wave == .fm ? (3.5, 2, 0.1) : nil)
            let audio = mix(bank, frames: 9_600)
            #expect(audio.left.allSatisfy { $0.isFinite }, "\(wave)")
            #expect(audio.left.map(abs).max() ?? 0 > 0.01, "\(wave)")
        }
    }

    @Test func theOldestVoiceIsReusedWhenThePoolIsFull() {
        let bank = VoiceBank(sampleRate: Self.rate)
        for _ in 0..<(VoiceBank.voiceCount + 10) { bank.start(.sine, 440, peak: 0.1, decay: 1, at: 0) }
        #expect(bank.activeCount == VoiceBank.voiceCount)
    }

    @Test func aGlideMovesTowardItsTarget() {
        let bank = VoiceBank(sampleRate: Self.rate)
        bank.start(.sine, 880, peak: 0.5, decay: 1, at: 0, glideFrom: 220, glideTime: 0.02)
        let audio = mix(bank, frames: 24_000)
        func crossings(_ range: Range<Int>) -> Int {
            var count = 0
            for i in range.dropFirst() where (audio.left[i - 1] < 0) != (audio.left[i] < 0) { count += 1 }
            return count
        }
        #expect(crossings(1_000..<2_000) < crossings(20_000..<21_000))
    }
}
