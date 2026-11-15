//
//  SfxEvent.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// One request to play a sound effect, with its numbers: a and c depend on the effect, b is the pan.
nonisolated struct SfxEvent: Sendable {
    var kind: Sfx
    var a: Float
    var b: Float
    var c: Float = 0
}
