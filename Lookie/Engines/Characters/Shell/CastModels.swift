//
//  CastModels.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SceneKit
import os

// The four Blender characters, read once from the designer's resting and moving files; every animal on screen gets its own copy.
final class CastModels {
    static let shared = CastModels()

    // One animal ready to hang in the scene, with the clips that make it rest and the clips that make it travel.
    struct Animal {
        let node: SCNNode
        let resting: [SCNAnimationPlayer]
        let moving: [SCNAnimationPlayer]
    }

    private var restingRoot: SCNNode?
    private var movingRoot: SCNNode?
    private var loaded = false
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "CastModels")

    // Reads both files now, so the first animal does not stall the page.
    func preload() {
        guard !loaded else { return }
        loaded = true
        restingRoot = Self.root(of: "animal_idle")
        movingRoot = Self.root(of: "animal_move")
    }

    // A fresh copy of one character with its two sets of clips, or nil when the files are missing.
    func animal(for kind: CritterKind) -> Animal? {
        preload()
        let name = CastLook.look(for: kind).partName
        guard let restingRoot, let movingRoot,
              let restingPart = restingRoot.childNode(withName: name, recursively: false),
              let movingPart = movingRoot.childNode(withName: name, recursively: false) else {
            Self.log.error("the \(name) character is not in the designer's files")
            return nil
        }
        let copy = restingRoot.clone()
        for child in copy.childNodes where child.name != name { child.removeFromParentNode() }
        guard let part = copy.childNode(withName: name, recursively: false) else { return nil }
        copy.position = SCNVector3(-restingPart.position.x, 0, -restingPart.position.z)

        let resting = Self.players(in: part)
        var moving: [SCNAnimationPlayer] = []
        movingPart.enumerateHierarchy { node, _ in
            guard !node.animationKeys.isEmpty, let target = Self.counterpart(of: node, below: movingPart, in: part) else { return }
            for key in node.animationKeys {
                guard let source = node.animationPlayer(forKey: key) else { continue }
                let player = SCNAnimationPlayer(animation: source.animation)
                target.addAnimationPlayer(player, forKey: "move-" + key)
                moving.append(player)
            }
        }
        return Animal(node: copy, resting: resting, moving: moving)
    }

    private static func root(of file: String) -> SCNNode? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "usdz", subdirectory: "characters")
                ?? Bundle.main.url(forResource: file, withExtension: "usdz"),
              let scene = try? SCNScene(url: url, options: nil) else {
            log.error("\(file).usdz could not be read")
            return nil
        }
        return scene.rootNode.childNode(withName: "root", recursively: false) ?? scene.rootNode
    }

    private static func players(in part: SCNNode) -> [SCNAnimationPlayer] {
        var found: [SCNAnimationPlayer] = []
        part.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                if let player = node.animationPlayer(forKey: key) { found.append(player) }
            }
        }
        return found
    }

    // The part of the other copy that has the same name path below the character's top part.
    private static func counterpart(of node: SCNNode, below top: SCNNode, in other: SCNNode) -> SCNNode? {
        var names: [String] = []
        var cursor: SCNNode? = node
        while let current = cursor, current !== top {
            names.append(current.name ?? "")
            cursor = current.parent
        }
        var target = other
        for name in names.reversed() {
            guard let next = target.childNode(withName: name, recursively: false) else { return nil }
            target = next
        }
        return target
    }
}
