//
//  Sfx.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// Every sound effect the app can ask for; each carries up to three small numbers (a, b, c), and b is usually the left-right pan.
nonisolated enum Sfx: UInt8, Sendable, CaseIterable {
    case blip
    case pop
    case fanfare
    case swap
    case fizzle
    case gurgle
    case pick
    case honk
    case critter
    case spurt
    case flow
    case drop
    case gluk
    case inkFlow
    case stretch
    case squish
    case snap
    case swirl
}
