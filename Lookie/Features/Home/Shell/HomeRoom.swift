//
//  HomeRoom.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import RealityKit
import UIKit

// The 3D art room behind the home page: its light is baked into pictures, so the room only swaps those pictures and the sky for the time of day, and lights the moving animals with one small light.
@MainActor
final class HomeRoom: RealityRoom {
    let root = Entity()
    let views: RoomViewHolders
    let camera: Entity?

    private let room: Entity
    private let manifest: HomeRoomManifest
    private let rig: RealityLightRig
    private var easelArt: [(model: ModelEntity, material: UnlitMaterial)] = []
    private var lightmapsOf: TimeOfDay?
    private var shown: TimeOfDay?

    private static let folder = "home-room"
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "HomeRoom")

    // Reads the manifest and the room file, which takes a moment.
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
        guard let room = await RealityRoomKit.load(roomURL, log: log) else { return nil }
        return HomeRoom(room: room, manifest: manifest)
    }

    private init(room: Entity, manifest: HomeRoomManifest) {
        self.room = room
        self.manifest = manifest
        views = RoomViewHolders(root: root)
        root.addChild(room)
        rig = RealityLightRig(in: root)
        camera = Self.camera(named: manifest.camera, in: room)
        RealityRoomKit.removeCameras(in: room, keeping: camera)
        lightmapsOf = manifest.embeddedTime
        prepareBakedMaterials()
        prepareBackdrops()
        prepareEaselArt()
        rig.light(RealityRoomKit.litModels(in: room))
        RealityRoomKit.loopAnimations(in: room)
        if camera == nil { Self.log.error("\(manifest.camera) is not in the room file") }
    }

    // Shows the room for a time of day: swaps the baked pictures when they differ, then the sky, the easel drawing and the animals' light. Does nothing when the room already shows it.
    func show(_ time: TimeOfDay, animated: Bool) async {
        guard time != shown, let look = manifest.look(for: time) else { return }
        if time != lightmapsOf {
            guard let pictures = await BakedRoomKit.pictures(look.lightmaps, folder: Self.folder, log: Self.log) else { return }
            guard !Task.isCancelled, let textures = RealityRoomKit.textures(pictures) else { return }
            RealityRoomKit.swapBaked(textures, in: room)
            lightmapsOf = time
        }
        guard !Task.isCancelled else { return }
        shown = time
        for name in manifest.backdrops {
            room.findEntity(named: name)?.isEnabled = name == look.backdrop
        }
        if let tint = look.pictureTint {
            for art in easelArt {
                var material = art.material
                material.color.tint = Self.color(linear: tint)
                RealityRoomKit.setMaterial(material, on: art.model)
            }
        }
        await rig.apply(look)
    }

    private static func color(linear: SIMD3<Double>) -> UIColor {
        func encode(_ v: Double) -> CGFloat {
            let c = min(max(v, 0), 1)
            return CGFloat(c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055)
        }
        return UIColor(red: encode(linear.x), green: encode(linear.y), blue: encode(linear.z), alpha: 1)
    }

    // The room file's camera, the one the designer framed the room with; RealityKit reads its angle as it is.
    private static func camera(named name: String, in room: Entity) -> Entity? {
        guard let holder = room.findEntity(named: name) else { return nil }
        var found: Entity?
        RealityRoomKit.visit(holder) { if found == nil, $0.components[PerspectiveCameraComponent.self] != nil { found = $0 } }
        return found
    }

    private func prepareBakedMaterials() {
        let atlasOf = Dictionary(manifest.materialForAtlas.map { ($0.value, $0.key) }, uniquingKeysWith: { first, _ in first })
        let found = RealityRoomKit.prepareBaked(in: room) { atlasOf[$0] }
        for atlas in manifest.atlases where !found.contains(atlas) {
            Self.log.error("no material for atlas \(atlas) in the room file")
        }
    }

    // The drawing on the easel is shown without light too; its brightness comes from a colour that multiplies the picture. The room file also glows the picture and gives it a bump map, which a flat material leaves out, so the colour is the only thing that sets how bright it is.
    private func prepareEaselArt() {
        guard let name = manifest.easelArtNode, let node = room.findEntity(named: name) else {
            Self.log.error("the easel drawing is not in the room file")
            return
        }
        for model in RealityRoomKit.models(in: node) {
            guard let first = model.model?.materials.first else { continue }
            let material = RealityRoomKit.flat(from: first, clamp: true)
            RealityRoomKit.setMaterial(material, on: model)
            easelArt.append((model, material))
        }
    }

    private func prepareBackdrops() {
        for name in manifest.backdrops {
            guard let backdrop = room.findEntity(named: name) else { continue }
            for model in RealityRoomKit.models(in: backdrop) {
                let materials = model.model?.materials ?? []
                model.model?.materials = materials.map { material in
                    var flat = RealityRoomKit.flat(from: material)
                    flat.faceCulling = .none
                    return flat
                }
            }
        }
    }
}
