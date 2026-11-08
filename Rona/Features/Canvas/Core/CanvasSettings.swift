//
//  CanvasSettings.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// What the settings menu and the eye button change; the character size always stays in its allowed range.
nonisolated struct CanvasSettings: Equatable, Sendable {
    var characterSize: Float = 1 {
        didSet { characterSize = min(max(characterSize, CanvasLayout.brushSizeRange.lowerBound), CanvasLayout.brushSizeRange.upperBound) }
    }
    var soundOn = true
    var showCamera = true
    var showOutline = true
}
