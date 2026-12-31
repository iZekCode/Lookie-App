//
//  CastLook.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import simd

// How one of the five Blender characters is placed in the app: the files it comes from, the name of its part in them, how big it is drawn, and how it moves.
nonisolated struct CastLook: Equatable, Sendable {
    var files = "animal"
    let partName: String
    let scale: Float
    let centre: SIMD3<Float>
    let followStiffness: Float
    let followDamping: Float
    let bobHeight: Float
    let bobRate: Float

    var restingFile: String { files + "_idle" }
    var movingFile: String { files + "_move" }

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
        case .frog:
            return CastLook(files: "frog", partName: "Frog_Root", scale: 0.18, centre: SIMD3(0, 0.85, 0),
                            followStiffness: 90, followDamping: 19, bobHeight: 0.01, bobRate: 1.8)
        }
    }

    static func moveBlend(speed: Float) -> Float {
        smoothStep(0.15, 1.2, speed)
    }
}
