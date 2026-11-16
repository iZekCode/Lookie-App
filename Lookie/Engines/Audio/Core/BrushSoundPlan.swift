//
//  BrushSoundPlan.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

// Everything the brushes should sound like this frame: synth effects for the paint, and orders for the recorded animal voices.
nonisolated struct BrushSoundPlan: Sendable {
    var effects: [SfxEvent] = []
    var voices: [CritterVoiceCommand] = []
}
