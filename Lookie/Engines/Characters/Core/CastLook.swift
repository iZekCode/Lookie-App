//
//  CastLook.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import simd

// How one of the four Blender characters is placed in the app: the name of its part in the designer's files, how big it is drawn, and how it moves.
nonisolated struct CastLook: Equatable, Sendable {
    // The name of the character's top part in animal_idle.usdz and animal_move.usdz.
    let partName: String
    // Blender units to app units; the characters are 2 to 3 Blender units wide.
    let scale: Float
    // The middle of the character in Blender units, so it can be centred on the spot where the hand holds it.
    let centre: SIMD3<Float>
    let followStiffness: Float
    let followDamping: Float
    // How high it bobs while it floats.
    let bobHeight: Float
    // How fast it bobs, in radians per second.
    let bobRate: Float

    static func look(for kind: CritterKind) -> CastLook {
        switch kind {
        case .snail:
            return CastLook(partName: "SN_Rig", scale: 0.22, centre: SIMD3(0, 0.9, 0),
                            followStiffness: 38, followDamping: 12, bobHeight: 0.01, bobRate: 1.3)
        case .ladybug:
            return CastLook(partName: "LB_Rig", scale: 0.22, centre: SIMD3(0, 0.55, 0),
                            followStiffness: 95, followDamping: 19.5, bobHeight: 0.02, bobRate: 2.2)
        case .butterfly:
            return CastLook(partName: "BF_Root", scale: 0.17, centre: SIMD3(0, 1.3, 0),
                            followStiffness: 95, followDamping: 19.5, bobHeight: 0.05, bobRate: 2.4)
        case .bee:
            return CastLook(partName: "Bee_Root", scale: 0.18, centre: SIMD3(0, 1.0, 0),
                            followStiffness: 80, followDamping: 16, bobHeight: 0.04, bobRate: 2.8)
        }
    }

    // How much the character shows its move clip: none while it rests, all of it when it travels fast.
    static func moveBlend(speed: Float) -> Float {
        smoothStep(0.15, 1.2, speed)
    }
}
