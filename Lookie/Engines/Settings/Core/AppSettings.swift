//
//  AppSettings.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// What the settings board changes, for every page of the app; every slider stays in its allowed range.
nonisolated struct AppSettings: Codable, Equatable, Sendable {
    static let sensitivityRange: ClosedRange<Float> = 1...3
    static let volumeRange: ClosedRange<Float> = 0...1
    static let defaultMusicVolume: Float = 0.5
    static let defaultEffectsVolume: Float = 1

    var characterSize: Float = 1 {
        didSet { characterSize = Self.clamped(characterSize, to: CanvasLayout.brushSizeRange) }
    }
    var sensitivity: Float = 1 {
        didSet { sensitivity = Self.clamped(sensitivity, to: Self.sensitivityRange) }
    }
    var musicVolume: Float = AppSettings.defaultMusicVolume {
        didSet { musicVolume = Self.clamped(musicVolume, to: Self.volumeRange) }
    }
    var effectsVolume: Float = AppSettings.defaultEffectsVolume {
        didSet { effectsVolume = Self.clamped(effectsVolume, to: Self.volumeRange) }
    }
    var voiceVolume: Float = 1 {
        didSet { voiceVolume = Self.clamped(voiceVolume, to: Self.volumeRange) }
    }

    private static func clamped(_ value: Float, to range: ClosedRange<Float>) -> Float {
        min(max(value, range.lowerBound), range.upperBound)
    }
}

extension AppSettings {
    // Reads saved settings one by one: a missing or damaged one goes back to its start value, and one that is too big or too small goes to the nearest allowed value.
    nonisolated init(from decoder: Decoder) throws {
        self.init()
        guard let saved = try? decoder.container(keyedBy: CodingKeys.self) else { return }
        func value(_ key: CodingKeys, or start: Float, in range: ClosedRange<Float>) -> Float {
            guard let value = try? saved.decode(Float.self, forKey: key), value.isFinite else { return start }
            return Self.clamped(value, to: range)
        }
        characterSize = value(.characterSize, or: characterSize, in: CanvasLayout.brushSizeRange)
        sensitivity = value(.sensitivity, or: sensitivity, in: Self.sensitivityRange)
        musicVolume = value(.musicVolume, or: musicVolume, in: Self.volumeRange)
        effectsVolume = value(.effectsVolume, or: effectsVolume, in: Self.volumeRange)
        voiceVolume = value(.voiceVolume, or: voiceVolume, in: Self.volumeRange)
    }
}
