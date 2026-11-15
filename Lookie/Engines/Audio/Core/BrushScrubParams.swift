//
//  BrushScrubParams.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

// What one hand is asking of the brush sound right now: how loud, how fast to move through the recording, how high and how bright.
nonisolated struct BrushScrubParams: Equatable, Sendable {
    var level: Float = 0
    var scrub: Float = 1
    var pitch: Float = 1
    var brightness: Float = 0.5
    var accent = false
}
