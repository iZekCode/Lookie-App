//
//  BrushReading.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

// What one hand's brush did this frame: how fast it goes, and whether a stroke began or ended.
nonisolated struct BrushReading: Equatable, Sendable {
    var level: Float = 0
    var strokeLength: Float = 0
    var began = false
    var ended = false
}
