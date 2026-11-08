//
//  SfxVoicing.swift
//  Rona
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
        case .splash:
            let s = 0.5 + 0.5 * min(max(e.a, 0), 1)
            bank.start(.noise, 0, peak: 0.22 * s, decay: 0.18, at: 0, pan: pan, filter: .bandPass(1400, q: 0.9, sr: sampleRate))
            bank.start(.sine, 520, peak: 0.12 * s, decay: 0.14, at: 0, pan: pan, glideFrom: 1100, glideTime: 0.05)
            bank.start(.noise, 0, peak: 0.08 * s, decay: 0.25, at: Int(0.05 * sampleRate), pan: -pan * 0.5,
                       filter: .bandPass(3200, q: 1.4, sr: sampleRate))
        case .sproing:
            bank.start(.sine, 180, peak: 0.28, decay: 0.5, at: 0, pan: pan, glideFrom: 900, glideTime: 0.05,
                       vibrato: (0.18, 14))
            bank.start(.fm, 360, peak: 0.08, decay: 0.4, at: 0, pan: pan, fm: (1.5, 2.5, 0.2))
        case .wobble:
            bank.start(.sine, 220, peak: 0.26, decay: 0.7, at: 0, pan: pan, glideFrom: 520, glideTime: 0.25,
                       vibrato: (0.25, 11))
            bank.start(.triangle, 110, peak: 0.1, decay: 0.6, at: 0, pan: pan, glideFrom: 260, glideTime: 0.25,
                       vibrato: (0.2, 11))
        case .whistleUp:
            bank.start(.sine, Pitch.hz(96), peak: 0.13, decay: 0.5, at: 0, attack: 0.03, glideFrom: Pitch.hz(60),
                       glideTime: 0.18, vibrato: (0.012, 7))
            bank.start(.noise, 0, peak: 0.03, decay: 0.4, at: 0, attack: 0.05, filter: .bandPass(2500, q: 1.5, sr: sampleRate))
        case .whistleDown:
            bank.start(.sine, Pitch.hz(60), peak: 0.13, decay: 0.5, at: 0, attack: 0.01, glideFrom: Pitch.hz(94),
                       glideTime: 0.2, vibrato: (0.012, 7))
            bank.start(.noise, 0, peak: 0.03, decay: 0.3, at: 0, filter: .bandPass(2000, q: 1.5, sr: sampleRate))
        case .quack:
            let bases: [Float] = [330, 290]
            for (k, base) in bases.enumerated() {
                bank.start(.square, base, peak: 0.2, decay: 0.12, at: Int(Float(k) * 0.15 * sampleRate), pan: pan,
                           attack: 0.004, glideFrom: base * 1.6, glideTime: 0.05, vibrato: (0.04, 40), cutoff: 1400)
                bank.start(.noise, 0, peak: 0.05, decay: 0.1, at: Int(Float(k) * 0.15 * sampleRate), pan: pan,
                           filter: .bandPass(1200, q: 1.5, sr: sampleRate))
            }
        case .splat:
            let s = 0.5 + 0.5 * min(max(e.a, 0), 1)
            bank.start(.noise, 0, peak: 0.3 * s, decay: 0.09, at: 0, pan: pan, filter: .bandPass(500, q: 1.5, sr: sampleRate))
            bank.start(.sine, 140, peak: 0.25 * s, decay: 0.1, at: 0, pan: pan, glideFrom: 400, glideTime: 0.03)
            bank.start(.noise, 0, peak: 0.1 * s, decay: 0.06, at: Int(0.03 * sampleRate), pan: -pan * 0.5,
                       filter: .bandPass(2200, q: 1.2, sr: sampleRate))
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
        case .bonk:
            bank.start(.sine, 110, peak: 0.35, decay: 0.18, at: 0, pan: pan, attack: 0.001, glideFrom: 320, glideTime: 0.04)
            bank.start(.sine, 900, peak: 0.12, decay: 0.05, at: 0, pan: pan, attack: 0.001)
            bank.start(.noise, 0, peak: 0.2, decay: 0.015, at: 0, pan: pan, filter: .bandPass(1800, q: 4, sr: sampleRate))
        case .chicken:
            for (k, base) in [Float(600), 560].enumerated() {
                let at = Int(Float(k) * 0.17 * sampleRate)
                bank.start(.square, base, peak: 0.13, decay: 0.3, at: at, pan: pan, attack: 0.01, glideFrom: base * 0.65,
                           glideTime: 0.03, vibrato: (0.08, 30), cutoff: 1800)
                bank.start(.square, base * 1.03, peak: 0.1, decay: 0.3, at: at, pan: pan, attack: 0.01,
                           glideFrom: base * 0.65, glideTime: 0.03, vibrato: (0.08, 33), cutoff: 1800)
            }
            bank.start(.noise, 0, peak: 0.05, decay: 0.3, at: 0, pan: pan, filter: .bandPass(1500, q: 1.2, sr: sampleRate))
        case .slurp:
            let f = 260 - 80 * min(max(e.a, 0), 1)
            bank.start(.sine, f * 0.6, peak: 0.16, decay: 0.2, at: 0, pan: pan, attack: 0.01, glideFrom: f * 1.6, glideTime: 0.12,
                       vibrato: (0.12, 22))
            bank.start(.noise, 0, peak: 0.12, decay: 0.18, at: 0, pan: pan, attack: 0.01,
                       filter: .bandPass(900, q: 1.4, sr: sampleRate))
        case .ooze:
            let top = 220 + 260 * min(max(e.a, 0), 1)
            bank.start(.sine, top, peak: 0.2, decay: 0.3, at: 0, pan: pan, attack: 0.01, glideFrom: top * 0.45, glideTime: 0.14,
                       vibrato: (0.1, 16))
            bank.start(.fm, top * 2, peak: 0.06, decay: 0.12, at: Int(0.05 * sampleRate), pan: pan, fm: (2.5, 1.5, 0.05))
            bank.start(.noise, 0, peak: 0.05, decay: 0.1, at: 0, pan: pan, filter: .bandPass(700, q: 1.5, sr: sampleRate))
        case .pour:
            // Played every ~0.1 s while held: overlapping washes of filtered noise make one running stream,
            // and a random glug or droplet now and then makes it sound like real liquid.
            let s = min(max(e.a, 0), 1)
            let wob = bank.noise()
            bank.start(.noise, 0, peak: 0.08 + 0.07 * s, decay: 0.3, at: 0, pan: pan, attack: 0.05,
                       filter: .bandPass(480 + 220 * s + 160 * wob, q: 1.2, sr: sampleRate))
            bank.start(.noise, 0, peak: 0.035, decay: 0.16, at: 0, pan: pan, attack: 0.03,
                       filter: .bandPass(1800 + 500 * wob, q: 2.5, sr: sampleRate))
            if bank.noise() > 0.1 {
                let f = 240 + 200 * (bank.noise() + 1) * 0.5 + 140 * s
                bank.start(.sine, f, peak: 0.11, decay: 0.09, at: Int((bank.noise() + 1) * 0.04 * sampleRate), pan: pan,
                           attack: 0.004, glideFrom: f * 0.5, glideTime: 0.05)
            }
        case .note:
            let i = min(max(Int((e.a * Float(Pitch.noteScale.count - 1)).rounded()), 0), Pitch.noteScale.count - 1)
            let f = Pitch.hz(Pitch.noteScale[i])
            switch Int(e.c.rounded()) {
            case 1:   // pluck
                bank.start(.triangle, f, peak: 0.13, decay: 0.22, at: 0, pan: pan, attack: 0.001, cutoff: 2600)
                bank.start(.triangle, f * 2, peak: 0.03, decay: 0.1, at: 0, pan: pan, attack: 0.001, cutoff: 3500)
            case 2:   // marimba
                bank.start(.sine, f * 0.5, peak: 0.17, decay: 0.3, at: 0, pan: pan, attack: 0.001)
                bank.start(.noise, 0, peak: 0.04, decay: 0.02, at: 0, pan: pan,
                           filter: .bandPass(1800, q: 2, sr: sampleRate))
            case 3:   // xylophone
                bank.start(.sine, f, peak: 0.12, decay: 0.3, at: 0, pan: pan, attack: 0.001)
                bank.start(.fm, f * 2, peak: 0.05, decay: 0.14, at: 0, pan: pan, fm: (3.5, 1.6, 0.05))
            default:  // bell
                bank.start(.sine, f, peak: 0.11, decay: 0.6, at: 0, pan: pan, attack: 0.001)
                bank.start(.fm, f * 2, peak: 0.05, decay: 0.3, at: 0, pan: pan, fm: (3.5, 1.6, 0.08))
            }
        case .poof:
            bank.start(.noise, 0, peak: 0.22, decay: 0.22, at: 0, pan: pan, attack: 0.01,
                       filter: .bandPass(1200, q: 0.6, sr: sampleRate))
            bank.start(.sine, 220, peak: 0.12, decay: 0.12, at: 0, pan: pan, glideFrom: 420, glideTime: 0.05)
            bank.start(.fm, Pitch.hz(88), peak: 0.05, decay: 0.3, at: Int(0.04 * sampleRate), pan: pan, fm: (3.5, 1.2, 0.1))
        }
    }
}
