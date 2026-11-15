//
//  SynthVoice.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// The kinds of raw sound a voice can make.
nonisolated enum Wave: UInt8 { case sine, triangle, square, fm, noise }

// One note or effect that is sounding right now: its pitch, loudness curve, filters and place left to right.
nonisolated struct SynthVoice {
    var active = false
    var delay = 0
    var wave: Wave = .sine
    var frequency: Float = 440
    var glideTarget: Float = 440
    var glideRate: Float = 0          // 0 = no glide
    var phase: Float = 0
    var modPhase: Float = 0
    var modRatio: Float = 2
    var modIndex: Float = 0
    var modDecay: Float = 1
    var amplitude: Float = 0
    var peak: Float = 0
    var attackStep: Float = 1
    var attacking = true
    var decay: Float = 0.999
    var vibratoDepth: Float = 0
    var vibratoRate: Float = 0
    var vibratoPhase: Float = 0
    var lowpass: Float = 1            // one-pole coefficient (1 = off)
    var lowState: Float = 0
    var useFilter = false
    var filter = Biquad()
    var left: Float = 0.7
    var right: Float = 0.7
}
