//
//  HomeRoom.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import SceneKit
import UIKit

// The 3D art room behind the home page: its light is baked into pictures, so the room only swaps those pictures and the sky for the time of day, and lights the moving animals with one small light.
final class HomeRoom {
    let scene: SCNScene
    // The camera the designer put in the room file.
    let cameraNode: SCNNode?

    // Strength 1 from the manifest to SceneKit intensities; raise one if the animals look too dark, lower it if they wash out.
    private let lightScale = 800.0, ambientScale = 600.0
    // The animals also get a warm glow like the room lamp that lights them in Blender; it grows as the sun or moon gets weaker, so night animals are not left blue and dark.
    private let glowScale = 300.0, glowColor = SIMD3<Double>(1, 0.85, 0.65)

    private let manifest: HomeRoomManifest
    private let lightNode = SCNNode(), ambientNode = SCNNode(), glowNode = SCNNode()
    private var materialsByAtlas: [String: [SCNMaterial]] = [:]
    private var lightmapsOf: TimeOfDay?
    private var shown: TimeOfDay?

    private static let folder = "home-room"
    private static let log = Logger(subsystem: "LittleCrew.Rona", category: "HomeRoom")

    // Reads the manifest and the room file away from the main thread, which takes a moment.
    static func load() async -> HomeRoom? {
        guard let manifestURL = url(for: "home_room_manifest.json"),
              let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(HomeRoomManifest.self, from: data) else {
            log.error("home_room_manifest.json is missing or cannot be read")
            return nil
        }
        guard let roomURL = url(for: "homepage_background.usdz") else {
            log.error("homepage_background.usdz is not in the app bundle")
            return nil
        }
        let started = Date()
        let scene = await Task.detached(priority: .userInitiated) { () -> SCNScene? in
            do {
                return try SCNScene(url: roomURL, options: nil)
            } catch {
                log.error("homepage_background.usdz did not load: \(error)")
                return nil
            }
        }.value
        guard let scene else { return nil }
        log.info("homepage_background.usdz loaded in \(Date().timeIntervalSince(started)) s")
        return HomeRoom(scene: scene, manifest: manifest)
    }

    private init(scene: SCNScene, manifest: HomeRoomManifest) {
        self.scene = scene
        self.manifest = manifest
        cameraNode = scene.rootNode.childNodes { node, _ in node.camera != nil }.first
        if let node = cameraNode, let imported = node.camera { node.camera = Self.freshCamera(like: imported) }
        lightmapsOf = manifest.embeddedTime
        loopAnimations()
        prepareBakedMaterials()
        prepareBackdrops()
        buildLights()
        if cameraNode == nil { Self.log.error("\(manifest.camera) is not in the room file") }
    }

    // Shows the room for a time of day: swaps the baked pictures when they differ, then the sky and the animals' light. Does nothing when the room already shows it.
    func show(_ time: TimeOfDay, animated: Bool) async {
        guard time != shown, let look = manifest.look(for: time) else { return }
        if time != lightmapsOf {
            guard let pictures = await Self.pictures(look.lightmaps) else { return }
            guard !Task.isCancelled else { return }
            for (atlas, image) in pictures {
                for material in materialsByAtlas[atlas] ?? [] { material.diffuse.contents = image }
            }
            lightmapsOf = time
        }
        guard !Task.isCancelled else { return }
        shown = time

        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 1.5 : 0
        for name in manifest.backdrops {
            scene.rootNode.childNode(withName: name, recursively: true)?.isHidden = name != look.backdrop
        }
        set(lightNode, direction: look.light.direction, color: look.light.color, intensity: look.light.strength * lightScale)
        set(ambientNode, direction: nil, color: look.ambient.color, intensity: look.ambient.strength * ambientScale)
        set(glowNode, direction: nil, color: glowColor, intensity: (1 - min(max(look.light.strength, 0), 1)) * glowScale)
        SCNTransaction.commit()
    }

    // The baked pictures are the whole light of the room, so those materials ignore every SceneKit light and show the picture as it is.
    private func prepareBakedMaterials() {
        let atlasOf = Dictionary(manifest.materialForAtlas.map { ($0.value, $0.key) }, uniquingKeysWith: { first, _ in first })
        scene.rootNode.enumerateHierarchy { node, _ in
            for material in node.geometry?.materials ?? [] {
                guard let name = material.name, let atlas = atlasOf[name] else { continue }
                Self.makeFlat(material)
                material.diffuse.wrapS = .clamp
                material.diffuse.wrapT = .clamp
                self.materialsByAtlas[atlas, default: []].append(material)
            }
        }
        for atlas in manifest.atlases where materialsByAtlas[atlas] == nil {
            Self.log.error("no material for atlas \(atlas) in the room file")
        }
    }

    // The sky pictures are shown without light too, and only the one for the time of day is visible.
    private func prepareBackdrops() {
        for name in manifest.backdrops {
            scene.rootNode.childNode(withName: name, recursively: true)?.enumerateHierarchy { node, _ in
                node.geometry?.materials.forEach(Self.makeFlat)
                node.castsShadow = false
            }
        }
    }

    private func loopAnimations() {
        scene.rootNode.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                guard let player = node.animationPlayer(forKey: key) else { continue }
                player.animation.repeatCount = .infinity
                player.play()
            }
        }
    }

    private func buildLights() {
        lightNode.light = SCNLight()
        lightNode.light?.type = .directional
        ambientNode.light = SCNLight()
        ambientNode.light?.type = .ambient
        glowNode.light = SCNLight()
        glowNode.light?.type = .ambient
        scene.rootNode.addChildNode(lightNode)
        scene.rootNode.addChildNode(ambientNode)
        scene.rootNode.addChildNode(glowNode)
    }

    private func set(_ node: SCNNode, direction: SIMD3<Double>?, color: SIMD3<Double>, intensity: Double) {
        if let d = direction {
            node.position = SCNVector3Zero
            node.look(at: SCNVector3(d.x, d.y, d.z))
        }
        node.light?.intensity = intensity
        node.light?.color = UIColor(red: color.x, green: color.y, blue: color.z, alpha: 1)
    }

    // A camera imported from the room file draws with a wrong lens (the room looks torn into a fan), so copy its view angle and depth range into a new camera.
    private static func freshCamera(like imported: SCNCamera) -> SCNCamera {
        let camera = SCNCamera()
        camera.projectionDirection = .vertical
        camera.fieldOfView = imported.fieldOfView
        camera.zNear = imported.zNear
        camera.zFar = imported.zFar
        return camera
    }

    private static func makeFlat(_ material: SCNMaterial) {
        material.lightingModel = .constant
        material.diffuse.mipFilter = .linear
        material.diffuse.minificationFilter = .linear
        material.diffuse.magnificationFilter = .linear
    }

    // Loads every picture of a look, decoded ahead so the first frame with them does not stall; nil when one is missing.
    private static func pictures(_ files: [String: String]) async -> [String: UIImage]? {
        var loaded: [String: UIImage] = [:]
        for (atlas, file) in files {
            guard let url = url(for: file) else {
                log.error("\(file) is not in the app bundle")
                return nil
            }
            let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                guard let image = UIImage(contentsOfFile: url.path) else { return nil }
                return await image.byPreparingForDisplay() ?? image
            }.value
            guard let image else {
                log.error("\(file) did not load")
                return nil
            }
            loaded[atlas] = image
        }
        return loaded
    }

    // The room files sit in the `home-room` folder; a path like "lightmaps/x.png" keeps its own folder inside it.
    private static func url(for path: String) -> URL? {
        let file = (path as NSString).lastPathComponent
        let name = (file as NSString).deletingPathExtension, ext = (file as NSString).pathExtension
        let inner = (path as NSString).deletingLastPathComponent
        let folders = inner.isEmpty ? [folder, nil] : ["\(folder)/\(inner)", inner, folder, nil]
        return folders.lazy.compactMap { Bundle.main.url(forResource: name, withExtension: ext, subdirectory: $0) }.first
    }
}
