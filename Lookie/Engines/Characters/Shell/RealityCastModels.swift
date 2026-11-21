//
//  RealityCastModels.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Foundation
import os
import RealityKit

// The four Blender characters for RealityKit, read once from the designer's resting and moving files; every animal on screen gets its own copy.
@MainActor
final class RealityCastModels {
    static let shared = RealityCastModels()

    // One animal ready to hang in the scene, with the clip that makes it rest and the clip that makes it travel; both play on `animated`, the character's own part.
    struct Animal {
        let entity: Entity
        let animated: Entity
        let resting: AnimationResource?
        let moving: AnimationResource?
    }

    private var restingRoot: Entity?
    private var movingRoot: Entity?
    private var loading: Task<Void, Never>?
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "RealityCastModels")

    var isLoaded: Bool { restingRoot != nil }

    func preload() async {
        if let loading { return await loading.value }
        let task = Task { @MainActor in
            restingRoot = await Self.root(of: "animal_idle")
            movingRoot = await Self.root(of: "animal_move")
        }
        loading = task
        await task.value
    }

    // A fresh copy of one character with its two clips, or nil while the files are not read yet or when they are missing.
    func animal(for kind: CritterKind) -> Animal? {
        let name = CastLook.look(for: kind).partName
        guard let restingRoot else { return nil }
        guard let restingPart = restingRoot.children.first(where: { $0.name == name }) else {
            Self.log.error("the \(name) character is not in the designer's files")
            return nil
        }
        let copy = restingRoot.clone(recursive: true)
        for child in Array(copy.children) where child.name != name { child.removeFromParent() }
        copy.position = SIMD3(-restingPart.position.x, 0, -restingPart.position.z)
        Self.showBothSides(copy)
        guard let part = copy.children.first(where: { $0.name == name }) else { return nil }
        let movingPart = movingRoot?.children.first { $0.name == name }
        return Animal(entity: copy, animated: part, resting: Self.clip(of: restingPart), moving: movingPart.flatMap(Self.clip(of:)))
    }

    // The clip that moves one character and everything on it, played on the character itself (the file's whole-scene clip would move it back to where it stands in the designer's file).
    private static func clip(of part: Entity) -> AnimationResource? {
        part.availableAnimations.first { $0.name == "default subtree animation" }
    }

    // The wings are thin sheets: SceneKit drew both their sides, RealityKit hides the back unless told, so a flapping wing showed holes.
    private static func showBothSides(_ entity: Entity) {
        var stack = [entity]
        while let next = stack.popLast() {
            stack.append(contentsOf: next.children)
            guard var model = next.components[ModelComponent.self] else { continue }
            model.materials = model.materials.map { material in
                guard var lit = material as? PhysicallyBasedMaterial else { return material }
                lit.faceCulling = .none
                return lit
            }
            next.components.set(model)
        }
    }

    private static func root(of file: String) async -> Entity? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "usdz", subdirectory: "characters")
                ?? Bundle.main.url(forResource: file, withExtension: "usdz"),
              let scene = await RealityRoomKit.load(url, log: log) else {
            log.error("\(file).usdz could not be read")
            return nil
        }
        return scene.children.first { $0.name == "root" } ?? scene
    }
}
