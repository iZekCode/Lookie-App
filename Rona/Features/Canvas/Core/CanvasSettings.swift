//
//  CanvasSettings.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// What the settings board and the camera button on the canvas change; every slider stays in its allowed range.
nonisolated struct CanvasSettings: Equatable, Sendable {
    static let sensitivityRange: ClosedRange<Float> = 1...3
    static let volumeRange: ClosedRange<Float> = 0...1

    // The brush size: how big the character is and how wide its paint line is.
    var characterSize: Float = 1 {
        didSet { characterSize = min(max(characterSize, CanvasLayout.brushSizeRange.lowerBound), CanvasLayout.brushSizeRange.upperBound) }
    }
    // How far the character moves for each bit the hand moves; 2 means a hand moving 2 cm makes it move 4 cm.
    var sensitivity: Float = 1 {
        didSet { sensitivity = min(max(sensitivity, Self.sensitivityRange.lowerBound), Self.sensitivityRange.upperBound) }
    }
    // Music and sound effects together; 0 is silent.
    var volume: Float = 1 {
        didSet { volume = min(max(volume, Self.volumeRange.lowerBound), Self.volumeRange.upperBound) }
    }
    // The spoken guide (the "Panduan" button on the canvas); the dotted picture itself always stays.
    var voiceGuide = true
    var cameraMode = CameraMode.off
}
