//
//  GrooveTune.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Plays one sixteenth note of the background music: it picks the drums, bass, strums and melody for that step.
nonisolated enum GrooveTune {
    // Starts the voices for `step` of `bar`; `energy` (0 to 1) swells the layers as the child moves.
    static func playStep(_ tune: Tune, step: Int, bar: Int, energy: Float, offset: Int, into bank: VoiceBank) {
        switch tune {
        case .groove: playGroove(step: step, bar: bar, energy: energy, offset: offset, into: bank)
        case .silly: playSilly(step: step, bar: bar, energy: energy, offset: offset, into: bank)
        }
    }

    // A bouncy 104 BPM garden tune: a soft kick, wood blocks, a shaker, a plucky bass, strums and a xylophone melody.
    private static func playGroove(step: Int, bar: Int, energy: Float, offset: Int, into bank: VoiceBank) {
        let sampleRate = bank.sampleRate
        let chord = bar % 4
        let section = bar % 8
        let root = GrooveScore.roots[chord]
        let groove: Float = 0.75 + 0.25 * energy

        // Soft thumpy kick on the beat, wood blocks on 2 and 4.
        if step % 8 == 0 {
            bank.start(.sine, 62, peak: 0.55, decay: 0.2, at: offset, attack: 0.002, glideFrom: 150, glideTime: 0.04)
        }
        if step == 4 || step == 12 || (section == 7 && step >= 12) {
            let peak: Float = step == 12 || step == 4 ? 0.16 : 0.1
            bank.start(.sine, 1100, peak: peak, decay: 0.05, at: offset, pan: 0.2, attack: 0.001, glideFrom: 1300, glideTime: 0.01)
            bank.start(.noise, 0, peak: peak * 0.7, decay: 0.02, at: offset, pan: 0.2,
                       filter: .bandPass(2000, q: 3, sr: sampleRate))
        }
        // Shaker: eighths, with the offbeats accented; sixteenths join in when the child moves.
        if step % 2 == 0 {
            let accent: Float = step % 4 == 2 ? 0.1 : 0.05
            bank.start(.noise, 0, peak: accent * groove, decay: 0.045, at: offset, pan: -0.3,
                       filter: .highPass(6500, q: 0.8, sr: sampleRate))
        } else if energy > 0.35 {
            bank.start(.noise, 0, peak: 0.03, decay: 0.025, at: offset, pan: 0.3, filter: .highPass(8000, q: 0.8, sr: sampleRate))
        }

        // Pizzicato bass
        if let interval = GrooveScore.bassSteps[step] {
            bank.start(.triangle, Pitch.hz(root + interval), peak: 0.3, decay: 0.16, at: offset, attack: 0.002, cutoff: 700 + 400 * energy)
        }

        // Ukulele strums on the offbeats: four plucks, a hair apart.
        if step == 6 || step == 10 || step == 14 || (step == 2 && energy > 0.6) {
            let level: Float = (0.05 + 0.04 * energy) * (step == 10 ? 0.75 : 1)
            let strum = GrooveScore.triads[chord] + [GrooveScore.triads[chord][0] + 12]
            for (k, note) in strum.enumerated() {
                bank.start(.triangle, Pitch.hz(note), peak: level, decay: 0.22, at: offset + Int(Float(k) * 0.011 * sampleRate),
                           pan: Float(k) * 0.3 - 0.45, attack: 0.001, cutoff: 3000)
            }
        }

        // Xylophone melody: always there, louder when the child plays.
        let note = GrooveScore.melody[section][step]
        if note > 0 {
            let lead: Float = 0.1 + 0.08 * energy
            bank.start(.sine, Pitch.hz(note), peak: lead, decay: 0.3, at: offset, pan: 0.1, attack: 0.001)
            bank.start(.fm, Pitch.hz(note + 12), peak: lead * 0.45, decay: 0.14, at: offset, pan: -0.1,
                       fm: (3.5, 1.6, 0.05))
        }

        // A little boing to close the phrase.
        if section == 7 && step == 15 {
            bank.start(.sine, Pitch.hz(91), peak: 0.1, decay: 0.3, at: offset, attack: 0.005, glideFrom: Pitch.hz(67), glideTime: 0.12,
                       vibrato: (0.02, 9))
        }
    }

    // A wobbly circus oom-pah: tuba and kick, off-beat chords, clicks, and a staccato kazoo.
    private static func playSilly(step: Int, bar: Int, energy: Float, offset: Int, into bank: VoiceBank) {
        let sampleRate = bank.sampleRate
        let chord = bar % 4
        let section = bar % 8

        if step % 8 == 0 {
            bank.start(.sine, 55, peak: 0.45, decay: 0.2, at: offset, attack: 0.001, glideFrom: 140, glideTime: 0.03)
            let oom = GrooveScore.sillyRoots[chord] + (step == 0 ? 0 : 7)
            bank.start(.square, Pitch.hz(oom), peak: 0.3, decay: 0.2, at: offset, attack: 0.004, cutoff: 520)
        }
        if step == 4 || step == 12 {
            for (k, note) in GrooveScore.sillyTriads[chord].enumerated() {
                bank.start(.square, Pitch.hz(note), peak: 0.05, decay: 0.09, at: offset,
                           pan: Float(k - 1) * 0.4, attack: 0.002, cutoff: 2200)
            }
        }
        if step % 4 == 2 {
            let high = step % 8 == 2
            bank.start(.sine, high ? 1250 : 880, peak: 0.1, decay: 0.035, at: offset, pan: high ? 0.35 : -0.35,
                       attack: 0.001, glideFrom: high ? 1500 : 1050, glideTime: 0.01)
        }

        let note = GrooveScore.sillyMelody[section][step]
        if note > 0 {
            let lead: Float = 0.1 + 0.05 * energy
            let scoop = step % 4 == 0 && section % 2 == 1
            bank.start(.square, Pitch.hz(note), peak: lead, decay: 0.2, at: offset, pan: 0.1, attack: 0.006,
                       glideFrom: scoop ? Pitch.hz(note - 2.5) : nil, glideTime: 0.04, vibrato: (0.014, 6), cutoff: 2400)
            bank.start(.noise, 0, peak: lead * 0.25, decay: 0.12, at: offset, pan: 0.1,
                       filter: .bandPass(Pitch.hz(note) * 2, q: 4, sr: sampleRate))
        }

        if section == 7 && step == 8 {
            bank.start(.sine, Pitch.hz(96), peak: 0.1, decay: 0.6, at: offset, attack: 0.02, glideFrom: Pitch.hz(62),
                       glideTime: 0.25, vibrato: (0.012, 7))
        }
        if section % 4 == 3 && step == 15 {
            bank.start(.sine, 800, peak: 0.1, decay: 0.12, at: offset, pan: -0.3, glideFrom: 300, glideTime: 0.04,
                       vibrato: (0.05, 20))
        }
    }
}
