//
//  CanvasSettings.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// What the settings board and the camera button on the canvas change; every slider stays in its allowed range.
nonisolated struct CanvasSettings: Codable, Equatable, Sendable {
    static let sensitivityRange: ClosedRange<Float> = 1...3
    static let volumeRange: ClosedRange<Float> = 0...1
    static let defaultMusicVolume: Float = 0.5
    static let defaultEffectsVolume: Float = 1

    var characterSize: Float = 1 {
        didSet { characterSize = min(max(characterSize, CanvasLayout.brushSizeRange.lowerBound), CanvasLayout.brushSizeRange.upperBound) }
    }
    var sensitivity: Float = 1 {
        didSet { sensitivity = min(max(sensitivity, Self.sensitivityRange.lowerBound), Self.sensitivityRange.upperBound) }
    }
    var musicVolume: Float = CanvasSettings.defaultMusicVolume {
        didSet { musicVolume = min(max(musicVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    var effectsVolume: Float = CanvasSettings.defaultEffectsVolume {
        didSet { effectsVolume = min(max(effectsVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    var voiceVolume: Float = 1 {
        didSet { voiceVolume = min(max(voiceVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    var cameraMode = CameraMode.overlay
}
