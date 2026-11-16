//
//  CanvasSettings.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// What the settings board and the camera button on the canvas change; every slider stays in its allowed range.
nonisolated struct CanvasSettings: Equatable, Sendable {
    static let sensitivityRange: ClosedRange<Float> = 1...3
    static let volumeRange: ClosedRange<Float> = 0...1
    static let defaultMusicVolume: Float = 0.5
    static let defaultEffectsVolume: Float = 1

    // The brush size: how big the character is and how wide its paint line is.
    var characterSize: Float = 1 {
        didSet { characterSize = min(max(characterSize, CanvasLayout.brushSizeRange.lowerBound), CanvasLayout.brushSizeRange.upperBound) }
    }
    // How far the character moves for each bit the hand moves; 2 means a hand moving 2 cm makes it move 4 cm.
    var sensitivity: Float = 1 {
        didSet { sensitivity = min(max(sensitivity, Self.sensitivityRange.lowerBound), Self.sensitivityRange.upperBound) }
    }
    // The songs behind the pages; 0 is silent. It starts at half.
    var musicVolume: Float = CanvasSettings.defaultMusicVolume {
        didSet { musicVolume = min(max(musicVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    // The brush, the taps and the other sound effects; 0 is silent.
    var effectsVolume: Float = CanvasSettings.defaultEffectsVolume {
        didSet { effectsVolume = min(max(effectsVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    // The spoken guide on a template (the voice command); it has its own slider, apart from the music and the effects, and 0 is silent. The dotted picture itself always stays.
    var voiceVolume: Float = 1 {
        didSet { voiceVolume = min(max(voiceVolume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    var cameraMode = CameraMode.off
}
