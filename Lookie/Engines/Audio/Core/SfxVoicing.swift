//
//  SfxVoicing.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Turns a sound effect request into the synth voices that make it (pops, blips, quacks, splashes and so on).
nonisolated enum SfxVoicing {
    // Starts the voices for `e` in the bank; the sound begins at the next mix.
    static func play(_ e: SfxEvent, into bank: VoiceBank) {
        let sampleRate = bank.sampleRate
        let pan = e.b
        switch e.kind {
        case .blip:
            let i = min(max(Int(e.a * Float(Pitch.blipScale.count)), 0), Pitch.blipScale.count - 1)
            let f = Pitch.hz(Pitch.blipScale[i])
            bank.start(.sine, f, peak: 0.17, decay: 0.16, at: 0, pan: pan, attack: 0.002, glideFrom: f * 0.7, glideTime: 0.025)
            bank.start(.fm, f * 2, peak: 0.04, decay: 0.12, at: 0, pan: pan, fm: (2, 1.2, 0.04))
        case .pop:
            bank.start(.noise, 0, peak: 0.5, decay: 0.07, at: 0, pan: pan, filter: .bandPass(1000, q: 0.7, sr: sampleRate))
            bank.start(.sine, 180, peak: 0.4, decay: 0.12, at: 0, pan: pan, glideFrom: 700, glideTime: 0.02)
            bank.start(.sine, Pitch.hz(96), peak: 0.08, decay: 0.2, at: Int(0.03 * sampleRate), pan: pan)
        case .fanfare:
            bank.start(.noise, 0, peak: 0.45, decay: 0.08, at: 0, filter: .bandPass(900, q: 0.7, sr: sampleRate))
            bank.start(.sine, 70, peak: 0.6, decay: 0.3, at: 0, glideFrom: 240, glideTime: 0.03)
            let notes: [Float] = [72, 76, 79, 84, 88, 91]
            for (k, n) in notes.enumerated() {
                bank.start(.fm, Pitch.hz(n), peak: 0.13, decay: 1.1, at: Int(Float(k) * 0.065 * sampleRate),
                           pan: Float(k) / 3 - 0.8, fm: (3.5, 2.0, 0.3))
            }
        case .swap:
            bank.start(.sine, Pitch.hz(84), peak: 0.1, decay: 0.08, at: 0, glideFrom: Pitch.hz(79), glideTime: 0.02)
            bank.start(.sine, Pitch.hz(91), peak: 0.08, decay: 0.1, at: Int(0.06 * sampleRate))
        case .gurgle:
            let wobble = min(max(Int((bank.noise() + 1) * 2.5), 0), 4)
            let f = Pitch.hz(60 + 12 * max(0, min(e.a, 1)) + Float(wobble))
            bank.start(.sine, f, peak: 0.09, decay: 0.07, at: 0, pan: pan, glideFrom: f * 0.6, glideTime: 0.02)
        case .pick:
            // Slurp up, then a bright two-note "ding" whose pitch matches the color.
            let base = Pitch.blipScale[min(max(Int(e.a), 0), 5) + 2]
            bank.start(.sine, 900, peak: 0.12, decay: 0.15, at: 0, pan: pan, glideFrom: 250, glideTime: 0.06)
            bank.start(.fm, Pitch.hz(base), peak: 0.15, decay: 0.7, at: Int(0.07 * sampleRate), pan: pan, fm: (3.5, 2.2, 0.15))
            bank.start(.fm, Pitch.hz(base + 7), peak: 0.12, decay: 0.8, at: Int(0.15 * sampleRate), pan: pan, fm: (3.5, 2.2, 0.15))
        case .honk:
            let bases: [Float] = [262, 330]
            for (k, base) in bases.enumerated() {
                let at = Int(Float(k) * 0.16 * sampleRate)
                bank.start(.square, base, peak: 0.16, decay: 0.25, at: at, attack: 0.01, glideFrom: base * 0.8,
                           glideTime: 0.03, cutoff: 2000)
                bank.start(.square, base * 1.012, peak: 0.12, decay: 0.25, at: at, attack: 0.01, glideFrom: base * 0.8,
                           glideTime: 0.03, cutoff: 2000)
            }
        case .fizzle:
            bank.start(.sine, 220, peak: 0.12, decay: 0.4, at: 0, glideFrom: 500, glideTime: 0.2)
            bank.start(.noise, 0, peak: 0.1, decay: 0.3, at: 0, filter: .bandPass(700, q: 0.8, sr: sampleRate))
        case .critter:
            critter(e, into: bank)
        case .spurt:
            // A splash: a soft swoosh of water, then a little handful of bubbles that pop out at random.
            let s = min(max(e.a, 0), 1)
            bank.start(.noise, 0, peak: 0.06 + 0.03 * s, decay: 0.2, at: 0, pan: pan, attack: 0.025,
                       filter: .bandPass(500 + 250 * s, q: 0.5, sr: sampleRate))
            bank.start(.noise, 0, peak: 0.025, decay: 0.12, at: Int(0.02 * sampleRate), pan: pan, attack: 0.01,
                       filter: .bandPass(1800 + 600 * s, q: 0.9, sr: sampleRate))
            for k in 0..<4 {
                bubble(bank, 420 + 1100 * unit(bank), peak: 0.05, decay: 0.06, at: Int(Float(k) * 0.03 * sampleRate) + Int(unit(bank) * 0.02 * sampleRate), pan: pan + 0.15 * bank.noise())
            }
        case .flow:
            // Water running: a low wash that never sounds the same twice, and a few tiny bubbles.
            let s = min(max(e.a, 0), 1)
            bank.start(.noise, 0, peak: 0.014 + 0.018 * s, decay: 0.3, at: 0, pan: pan, attack: 0.09,
                       filter: .bandPass(380 + 300 * s + 140 * bank.noise(), q: 0.5, sr: sampleRate))
            bank.start(.noise, 0, peak: 0.006 + 0.01 * s, decay: 0.2, at: Int(unit(bank) * 0.04 * sampleRate), pan: pan - 0.2 * bank.noise(), attack: 0.06,
                       filter: .bandPass(1100 + 800 * unit(bank), q: 0.8, sr: sampleRate))
            for _ in 0..<(1 + Int(2 * s)) where unit(bank) > 0.25 {
                bubble(bank, 600 + 1500 * unit(bank), peak: 0.012 + 0.02 * s, decay: 0.045, at: Int(unit(bank) * 0.1 * sampleRate), pan: pan + 0.3 * bank.noise())
            }
        case .drop:
            let i = min(max(Int(e.a * Float(Pitch.blipScale.count)), 0), Pitch.blipScale.count - 1)
            let f = Pitch.hz(Pitch.blipScale[i] - 12)
            if e.c >= 1.5 {
                // The first big blob of ink coming out: one round bubble and a trail of small ones.
                bubble(bank, 230, peak: 0.16, decay: 0.28, at: 0, pan: pan, rise: 2.2, speed: 0.14)
                for k in 0..<4 {
                    bubble(bank, 500 + 900 * unit(bank), peak: 0.05, decay: 0.06, at: Int((0.08 + Float(k) * 0.05) * sampleRate), pan: pan + 0.2 * bank.noise())
                }
            } else if e.c >= 0.5 {
                bubble(bank, f * 0.9, peak: 0.07, decay: 0.12, at: 0, pan: pan, rise: 0.8)
            } else {
                // A water drop: a quick bubble and a softer echo of it.
                bubble(bank, f, peak: 0.06, decay: 0.11, at: 0, pan: pan)
                bubble(bank, f * 1.34, peak: 0.022, decay: 0.09, at: Int(0.055 * sampleRate), pan: pan)
            }
        case .inkFlow:
            // Ink or water running while the brush is held: a soft wash with lots of little bubbles.
            let s = min(max(e.a, 0), 1)
            bank.start(.noise, 0, peak: 0.028 + 0.028 * s, decay: 0.3, at: 0, pan: pan, attack: 0.07,
                       filter: .bandPass(520 + 260 * s + 120 * bank.noise(), q: 0.55, sr: sampleRate))
            bank.start(.noise, 0, peak: 0.01 + 0.01 * s, decay: 0.2, at: Int(unit(bank) * 0.04 * sampleRate), pan: pan - 0.2 * bank.noise(), attack: 0.05,
                       filter: .bandPass(1300 + 700 * unit(bank), q: 0.8, sr: sampleRate))
            for _ in 0..<3 where unit(bank) > 0.2 {
                bubble(bank, 350 + 1100 * unit(bank) + 150 * s, peak: 0.04, decay: 0.07, at: Int(unit(bank) * 0.1 * sampleRate), pan: pan + 0.3 * bank.noise())
            }
        case .stretch:
            // One long soft rubbery stretch sound that glides up a little as the painting is pulled further, swells and gets a rubbing hiss with the speed of the pull, and fades when it stops.
            if e.a < 0 {
                bank.releaseHeld()
            } else {
                let reach = min(max(e.a, 0), 1)
                let speed = min(abs(e.c), 1)
                bank.hold(pitch: 210 * pow(2, reach * 1.2), level: speed.squareRoot(), brightness: speed, pan: pan)
            }
        case .squish:
            // A soft rubbery "bwup": a round low blob that dips, a tiny tap of air and a wet bubble.
            let strength = min(max(e.a, 0), 1)
            let f = 150 + 40 * unit(bank)
            bank.start(.sine, f, peak: 0.07 + 0.1 * strength, decay: 0.1 + 0.08 * strength, at: 0, pan: pan, attack: 0.004,
                       glideFrom: f * (1.6 + 0.6 * strength), glideTime: 0.045)
            bank.start(.noise, 0, peak: 0.02 + 0.04 * strength, decay: 0.04, at: 0, pan: pan, attack: 0.002,
                       filter: .bandPass(700 + 600 * strength, q: 0.8, sr: sampleRate))
            if strength > 0.3 {
                bubble(bank, 320 + 260 * unit(bank), peak: 0.03 + 0.03 * strength, decay: 0.07, at: Int(0.06 * sampleRate), pan: pan, rise: 1.5, speed: 0.04)
            }
        case .snap:
            // A bouncy "boi-oi-oing": a sine that swoops down and wobbles like a toy spring, then a couple of soft wet bubbles. A bigger pull is higher and rings longer.
            let strength = min(max(e.a, 0), 1)
            let f = Pitch.hz(Self.stretchScale[2]) * (0.9 + 0.2 * unit(bank))
            bank.start(.sine, f, peak: 0.12 + 0.07 * strength, decay: 0.25 + 0.3 * strength, at: 0, pan: pan, attack: 0.004,
                       glideFrom: f * (1.9 + 0.9 * strength), glideTime: 0.05 + 0.03 * strength, vibrato: (0.16, 9 + 4 * strength))
            bubble(bank, 380 + 120 * unit(bank), peak: 0.03 + 0.03 * strength, decay: 0.08, at: Int(0.11 * sampleRate), pan: pan, rise: 1.5, speed: 0.04)
            if strength > 0.4 {
                bubble(bank, 480 + 160 * unit(bank), peak: 0.02 + 0.025 * strength, decay: 0.06, at: Int(0.19 * sampleRate), pan: pan, rise: 1.6, speed: 0.04)
            }
        case .gluk:
            // "glu-k": a round blob of ink that dips and pops back up, with a few bubbles breaking after it.
            let s = min(max(e.a, 0), 1)
            let top = 300 + 260 * unit(bank) - 60 * s
            bank.start(.sine, top * 0.5, peak: 0.15, decay: 0.11, at: 0, pan: pan, attack: 0.008, glideFrom: top, glideTime: 0.055)
            bubble(bank, top * 0.9, peak: 0.12, decay: 0.14, at: Int(0.07 * sampleRate), pan: pan, rise: 2, speed: 0.06)
            bank.start(.noise, 0, peak: 0.03, decay: 0.12, at: Int(0.05 * sampleRate), pan: pan, attack: 0.02,
                       filter: .bandPass(700, q: 0.7, sr: sampleRate))
            for k in 0..<2 where unit(bank) > 0.3 {
                bubble(bank, 700 + 900 * unit(bank), peak: 0.035, decay: 0.05, at: Int((0.16 + Float(k) * 0.04) * sampleRate), pan: pan + 0.2 * bank.noise())
            }
        }
    }

    // A happy scale for the painting's stretch sounds, from C5 up two octaves of a pentatonic.
    private static let stretchScale: [Float] = [72, 74, 76, 79, 81, 84, 86, 88, 91, 93]

    // A random number from 0 to 1 out of the bank's repeatable noise.
    private static func unit(_ bank: VoiceBank) -> Float { (bank.noise() + 1) / 2 }

    // One water bubble: a short sine whose pitch slides up as it pops, the way a real bubble does (`rise` is how far up, `speed` how fast).
    private static func bubble(_ bank: VoiceBank, _ frequency: Float, peak: Float, decay: Float, at delay: Int, pan: Float,
                               rise: Float = 1.7, speed: Float = 0.025) {
        bank.start(.sine, frequency, peak: peak, decay: decay, at: delay, pan: min(max(pan, -1), 1), attack: 0.002,
                   glideFrom: frequency / rise, glideTime: speed)
    }

    // The little chat of each brush animal, soft and dreamy: ladybug "bip-bip", butterfly a bell twinkle, bee a short "bzz" and snail a "blup". Moment 1 is a happy chat in the middle of a stroke, 2 a goodbye as the brush lifts.
    private static func critter(_ e: SfxEvent, into bank: VoiceBank) {
        let sampleRate = bank.sampleRate
        let pan = e.b
        let bye = e.c >= 1.5
        let shift = Float(min(max(Int((bank.noise() + 1) * 1.5), 0), 2)) * 2
        switch min(max(Int(e.a.rounded()), 0), 3) {
        case 0:
            for (k, n) in (bye ? [Float(79)] : [88, 91]).enumerated() {
                let f = Pitch.hz(n + shift)
                let at = Int(Float(k) * 0.09 * sampleRate)
                bank.start(.sine, f, peak: 0.12, decay: 0.16, at: at, pan: pan, attack: 0.006,
                           glideFrom: bye ? f * 1.25 : f * 0.78, glideTime: 0.03)
                bank.start(.fm, f * 2, peak: 0.02, decay: 0.12, at: at, pan: pan, fm: (2, 1, 0.04))
            }
        case 1:
            for (k, n) in (bye ? [Float(96), 91, 88] : [88, 91, 96]).enumerated() {
                let f = Pitch.hz(n + shift)
                let at = Int(Float(k) * 0.07 * sampleRate)
                bank.start(.fm, f, peak: 0.045, decay: 0.7, at: at, pan: pan, attack: 0.01, fm: (3, 0.8, 0.2))
                bank.start(.sine, f * 1.004, peak: 0.02, decay: 0.7, at: at, pan: pan, attack: 0.01)
            }
        case 2:
            bank.start(.triangle, 190, peak: 0.07, decay: 0.15, at: 0, pan: pan, attack: 0.03, glideFrom: bye ? 260 : 140, glideTime: 0.1,
                       vibrato: (0.035, 38), cutoff: 520)
            bank.start(.sine, Pitch.hz((bye ? 67 : 72) + shift), peak: 0.09, decay: 0.14, at: Int(0.1 * sampleRate), pan: pan,
                       attack: 0.005, glideFrom: Pitch.hz(66 + shift), glideTime: 0.03)
        default:
            let base = Pitch.hz(55 + shift)
            bank.start(.sine, bye ? base * 0.8 : base * 1.4, peak: 0.14, decay: 0.3, at: 0, pan: pan, attack: 0.04,
                       glideFrom: bye ? base * 1.5 : base * 0.8, glideTime: 0.1, vibrato: (0.05, 6))
            bank.start(.sine, Pitch.hz(74 + shift), peak: 0.06, decay: 0.1, at: Int(0.12 * sampleRate), pan: pan,
                       attack: 0.005, glideFrom: Pitch.hz(62 + shift), glideTime: 0.04)
        }
    }
}
