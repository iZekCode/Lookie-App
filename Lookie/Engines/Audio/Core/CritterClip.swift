//
//  CritterClip.swift
//  Lookie
//
//  Created by Rizki Laeli on 16/11/26.
//

// The recorded animal voices in Resources/Sound, how long each really sounds (the rest is quiet), and which animal says which.
nonisolated enum CritterClip: String, Sendable, CaseIterable {
    case wii, wii2, wihi, wihi2, wohoo, woo

    var fileName: String { rawValue }

    var seconds: Float {
        switch self {
        case .wii: 2.8
        case .wii2: 0.3
        case .wihi: 1.3
        case .wihi2: 0.9
        case .wohoo: 1.1
        case .woo: 0.8
        }
    }

    // The short hello when a stroke starts.
    static func hello(for tool: PaintTool) -> CritterClip {
        switch tool {
        case .ladybug: .wii2
        case .butterfly: .wihi
        case .bee: .wii2
        case .snail: .woo
        }
    }

    // The long voice that follows the hand when it is pulled fast.
    static func pull(for tool: PaintTool) -> CritterClip {
        switch tool {
        case .ladybug: .wihi2
        case .butterfly: .wii
        case .bee: .wohoo
        case .snail: .wohoo
        }
    }

    // A small animal talks higher and quicker, a snail deeper and slower.
    static func baseRate(for tool: PaintTool) -> Float {
        switch tool {
        case .ladybug: 0.97
        case .butterfly: 0.88
        case .bee: 1.05
        case .snail: 0.68
        }
    }
}
