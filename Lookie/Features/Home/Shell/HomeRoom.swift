//
//  HomeRoom.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import SceneKit
import UIKit

// The 3D art room behind the home page: its light is baked into pictures, so the room only swaps those pictures and the sky for the time of day, and lights the moving animals with one small light.
final class HomeRoom {
    let scene: SCNScene
    let cameraNode: SCNNode?

    private let manifest: HomeRoomManifest
    private let rig: RoomLightRig
    private var materialsByAtlas: [String: [SCNMaterial]] = [:]
    private var easelArtMaterials: [SCNMaterial] = []
    private var lightmapsOf: TimeOfDay?
    private var shown: TimeOfDay?

    private static let folder = "home-room"
    private static let easelTitle = "Lookie"
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "HomeRoom")

    // Reads the manifest and the room file away from the main thread, which takes a moment.
    static func load() async -> HomeRoom? {
        guard let manifestURL = BakedRoomKit.url(for: "home_room_manifest.json", folder: folder),
              let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(HomeRoomManifest.self, from: data) else {
            log.error("home_room_manifest.json is missing or cannot be read")
            return nil
        }
        guard let roomURL = BakedRoomKit.url(for: "homepage_background.usdz", folder: folder) else {
            log.error("homepage_background.usdz is not in the app bundle")
            return nil
        }
        guard let scene = await BakedRoomKit.loadScene(roomURL, log: log) else { return nil }
        return HomeRoom(scene: scene, manifest: manifest)
    }

    private init(scene: SCNScene, manifest: HomeRoomManifest) {
        self.scene = scene
        self.manifest = manifest
        rig = RoomLightRig(in: scene.rootNode)
        cameraNode = scene.rootNode.childNodes { node, _ in node.camera != nil }.first
        if let node = cameraNode, let imported = node.camera { node.camera = BakedRoomKit.freshCamera(like: imported) }
        lightmapsOf = manifest.embeddedTime
        BakedRoomKit.loopAnimations(in: scene.rootNode)
        prepareBakedMaterials()
        prepareBackdrops()
        prepareEaselArt()
        if cameraNode == nil { Self.log.error("\(manifest.camera) is not in the room file") }
    }

    // Shows the room for a time of day: swaps the baked pictures when they differ, then the sky and the animals' light. Does nothing when the room already shows it.
    func show(_ time: TimeOfDay, animated: Bool) async {
        guard time != shown, let look = manifest.look(for: time) else { return }
        if time != lightmapsOf {
            guard let pictures = await BakedRoomKit.pictures(look.lightmaps, folder: Self.folder, log: Self.log) else { return }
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
        rig.apply(look)
        if let tint = look.pictureTint {
            for material in easelArtMaterials { material.multiply.contents = Self.color(linear: tint) }
        }
        SCNTransaction.commit()
    }

    // A material picture can be a UIImage, a file, or a piece of the room file itself (its address ends in ?offset=…&size=…).
    private static func image(of contents: Any?) -> UIImage? {
        switch contents {
        case let image as UIImage: return image
        case let path as String: return UIImage(contentsOfFile: path)
        case let url as URL:
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard let offset = query.first(where: { $0.name == "offset" })?.value.flatMap(UInt64.init),
                  let size = query.first(where: { $0.name == "size" })?.value.flatMap(Int.init),
                  let file = try? FileHandle(forReadingFrom: url) else { return UIImage(contentsOfFile: url.path) }
            defer { try? file.close() }
            try? file.seek(toOffset: offset)
            return (try? file.read(upToCount: size)).flatMap { UIImage(data: $0) }
        default: return nil
        }
    }

    // The tint in the manifest is a linear brightness factor; SceneKit reads a colour as sRGB, so convert it first.
    private static func color(linear: SIMD3<Double>) -> UIColor {
        func encode(_ v: Double) -> CGFloat {
            let c = min(max(v, 0), 1)
            return CGFloat(c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055)
        }
        return UIColor(red: encode(linear.x), green: encode(linear.y), blue: encode(linear.z), alpha: 1)
    }

    private func prepareBakedMaterials() {
        let atlasOf = Dictionary(manifest.materialForAtlas.map { ($0.value, $0.key) }, uniquingKeysWith: { first, _ in first })
        scene.rootNode.enumerateHierarchy { node, _ in
            for material in node.geometry?.materials ?? [] {
                guard let name = material.name, let atlas = atlasOf[name] else { continue }
                BakedRoomKit.makeFlat(material)
                material.diffuse.wrapS = .clamp
                material.diffuse.wrapT = .clamp
                self.materialsByAtlas[atlas, default: []].append(material)
            }
        }
        for atlas in manifest.atlases where materialsByAtlas[atlas] == nil {
            Self.log.error("no material for atlas \(atlas) in the room file")
        }
    }

    // The drawing on the easel is shown without light too; its brightness comes from a colour that multiplies the picture.
    private func prepareEaselArt() {
        guard let name = manifest.easelArtNode,
              let node = scene.rootNode.childNode(withName: name, recursively: true) else {
            Self.log.error("the easel drawing is not in the room file")
            return
        }
        node.castsShadow = false
        node.enumerateHierarchy { child, _ in
            for material in child.geometry?.materials ?? [] {
                BakedRoomKit.makeFlat(material)
                material.diffuse.wrapS = .clamp
                material.diffuse.wrapT = .clamp
                if let picture = Self.image(of: material.diffuse.contents) {
                    material.diffuse.contents = EaselTitle.drawing(picture, title: Self.easelTitle)
                }
                self.easelArtMaterials.append(material)
            }
        }
    }

    // The sky pictures are shown without light too, and only the one for the time of day is visible.
    private func prepareBackdrops() {
        for name in manifest.backdrops {
            scene.rootNode.childNode(withName: name, recursively: true)?.enumerateHierarchy { node, _ in
                node.geometry?.materials.forEach(BakedRoomKit.makeFlat)
                node.castsShadow = false
            }
        }
    }
}
