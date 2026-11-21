//
//  GalleryRoom.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import RealityKit
import UIKit

// The gallery as one row of baked 3D rooms, the same world as the home room: the first room has the window and the animals (and two frames), every room after it is the same room with four frames, side by side. The frames are part of the designer's room files, one for each named slot (Slot_R1_00, Slot_R2_00 and so on); a frame shows only when a painting hangs in it, and the camera slides from room to room. The light is baked into pictures, so the rooms only swap those pictures and the sky for the time of day.
@MainActor
final class GalleryRoom {
    let root = Entity()
    let camera = Entity()

    private struct Slot {
        let id: Painting.ID
        let entity: Entity
        let paper: GalleryPaper
        let baseScale: SIMD3<Float>
        var loaded = false
        var generation = 0
    }

    // A frame from a room file: the whole frame (wood, paper and shadow) and its paper.
    private struct BakedFrame {
        let entity: Entity
        let paper: GalleryPaper
    }

    // Marks a mesh that shows a baked picture, so a new time of day can swap it: the picture's name and which of the mesh's materials show it.
    struct BakedAtlasComponent: Component {
        var atlas: String
        var indices: [Int]
    }

    private let manifest: GalleryRoomManifest
    private var thumbnails: GalleryThumbnails?
    private let firstRoom: Entity
    private let rig: RealityLightRig
    private let furtherRoom: Entity
    private let frameTemplate: Entity
    private let slotShadow: UnlitMaterial?
    private let wallEntity = Entity()
    private let popupEntity = Entity()
    private let dimEntity = Entity()
    private var wallPapers: [String: GalleryPaper] = [:]
    private var wallPaperSizes: [String: SIMD2<Float>] = [:]
    private var wallOrder: [String] = []
    private var popupPaper: GalleryPaper?
    private var atlasTextures: [String: TextureResource] = [:]
    private var slots: [Slot] = []
    private var bakedFrames: [Int: [BakedFrame]] = [:]
    private var lightmapsOf: TimeOfDay? = GalleryRoomManifest.embeddedTime
    private var shown: TimeOfDay?
    private var room = 0
    private var holders: [Entity] = []

    private static let folder = "gallery-room"
    private static let floatGroup = ModelSortGroup(depthPass: nil)
    private static let wallOrder: Int32 = 100
    private static let dimOrder: Int32 = 500
    private static let popupOrder: Int32 = 1000
    private static let dimThickening: Float = 1.32
    private static let backdropGrowth: Float = 1.5
    private static let shadowDepthStep: Float = 0.001
    private static let waterRise: Float = 1.15
    private static let beeLift = SIMD3<Float>(0, -0.25, 0.6)
    private static let slotShadowOpacity: Float = 0.30
    private static let slotWood: UnlitMaterial = {
        var material = RealityRoomKit.flat(UIColor(red: 0.58, green: 0.38, blue: 0.19, alpha: 1))
        material.faceCulling = .none
        return material
    }()
    private static let shadowSize = SIMD2<Float>(2.4264, 1.8039)
    private static let shadowDrop: Float = 0.09
    private static let shadowGap: Float = 0.0054
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "GalleryRoom")

    // The three room files, the shadow picture and the manifest; nil when one is missing or cannot be read.
    static func load() async -> GalleryRoom? {
        BakedAtlasComponent.registerComponent()
        guard let manifestURL = BakedRoomKit.url(for: "gallery_manifest.json", folder: folder),
              let data = try? Data(contentsOf: manifestURL),
              let manifest = try? GalleryRoomManifest.decoder.decode(GalleryRoomManifest.self, from: data) else {
            log.error("gallery_manifest.json is missing or cannot be read")
            return nil
        }
        guard let firstURL = BakedRoomKit.url(for: "Room_01.usdz", folder: folder),
              let moduleURL = BakedRoomKit.url(for: "Room_02.usdz", folder: folder),
              let frameURL = BakedRoomKit.url(for: "painting_frame.usdz", folder: folder) else {
            log.error("a gallery room file is not in the app bundle")
            return nil
        }
        async let first = RealityRoomKit.load(firstURL, log: log)
        async let module = RealityRoomKit.load(moduleURL, log: log)
        async let frame = RealityRoomKit.load(frameURL, log: log)
        guard let first = await first, let module = await module, let frame = await frame,
              let template = frame.findEntity(named: "ArtFrame"),
              let moduleRoot = module.children.first(where: { $0.name == "root" }) else {
            log.error("a gallery room file has no room in it")
            return nil
        }
        let shadowTexture = BakedRoomKit.url(for: "frame_shadow.png", folder: folder)
            .flatMap { UIImage(contentsOfFile: $0.path) }
            .flatMap(RealityRoomKit.texture(of:))
        let room = GalleryRoom(first: first, moduleRoot: moduleRoot, frameTemplate: template, frameShadow: shadowTexture, manifest: manifest)
        return room
    }

    private init(first: Entity, moduleRoot: Entity, frameTemplate: Entity, frameShadow: TextureResource?, manifest: GalleryRoomManifest) {
        self.manifest = manifest
        self.frameTemplate = frameTemplate
        firstRoom = first
        furtherRoom = moduleRoot
        moduleRoot.removeFromParent()
        frameTemplate.removeFromParent()
        slotShadow = frameShadow.map { Self.shadowMaterial($0, opacity: Self.slotShadowOpacity) }
        root.addChild(first)
        rig = RealityLightRig(in: root)
        for room in [first, moduleRoot] { Self.removeCameras(in: room) }
        prepareBakedMaterials(in: first)
        prepareBakedMaterials(in: moduleRoot)
        prepareBackdrops()
        prepareAquarium()
        liftBee()
        prepareFrame()
        bakedFrames[0] = prepareBakedFrames(in: first)
        rig.light(RealityRoomKit.models(in: first).filter(Self.isLit))
        RealityRoomKit.loopAnimations(in: first)
        if let bee = firstRoom.findEntity(named: "bee-lift")?.children.first { RealityRoomKit.loopAnimations(in: bee) }
        buildCamera()
    }

    func attach(thumbnails: GalleryThumbnails) {
        self.thumbnails = thumbnails
    }

    // MARK: Views

    // A view that draws the rooms hands them this holder; the rooms move into the newest holder, and back to the one before when it is let go.
    func claim(_ holder: Entity) {
        holders.removeAll { $0 === holder }
        holders.append(holder)
        holder.addChild(root)
    }

    func release(_ holder: Entity) {
        holders.removeAll { $0 === holder }
        if root.parent === holder, let last = holders.last { last.addChild(root) }
    }

    // MARK: Paintings

    // Hangs these paintings (newest first) in the frames, building as many rooms as they need; replaces what hung before. A frame without a painting stays hidden.
    func hang(_ ids: [Painting.ID]) {
        clearWall()
        let roomCount = GallerySlides(paintingCount: ids.count).slideCount
        addFurtherRooms(count: roomCount)
        hideBakedFrames()
        slots = ids.enumerated().map { place, id in
            let frame = bakedFrame(place: place)
            frame.entity.isEnabled = true
            frame.paper.show(nil)
            return Slot(id: id, entity: frame.entity, paper: frame.paper, baseScale: frame.entity.scale)
        }
        loadPictures()
    }

    func showFirstRoom() {
        hang([])
        focus(room: 0, animated: false)
    }

    func layout(aspect: Float) {
        camera.position.y = GalleryRoomLayout.cameraHeight(aspect: aspect)
    }

    func focus(room: Int, animated: Bool) {
        self.room = room
        var target = camera.transform
        target.translation.x = GalleryRoomLayout.cameraX(room: room)
        if animated {
            camera.move(to: target, relativeTo: camera.parent, duration: 0.6, timingFunction: .easeInOut)
        } else {
            camera.stopAllAnimations()
            camera.transform = target
        }
        loadPictures()
    }

    // The animals and the frames cheer the new painting: it pops out a little and springs back.
    func cheer(place: Int) {
        guard slots.indices.contains(place) else { return }
        let entity = slots[place].entity
        let base = slots[place].baseScale
        entity.scale = base * 1.18
        var target = entity.transform
        target.scale = base
        entity.move(to: target, relativeTo: entity.parent, duration: 0.5,
                    timingFunction: .cubicBezier(controlPoint1: [0.2, 1.6], controlPoint2: [0.4, 1]))
    }

    // Shows the rooms for a time of day: swaps the baked pictures when they differ, then the sky and the light for the animals. Does nothing when they already show it.
    func show(_ time: TimeOfDay, animated: Bool) async {
        guard time != shown else { return }
        let look = manifest.look(for: time)
        if time != lightmapsOf, Self.hasLightmaps(look) {
            guard let pictures = await BakedRoomKit.pictures(look.lightmaps, folder: Self.folder, log: Self.log) else { return }
            guard !Task.isCancelled else { return }
            var textures: [String: TextureResource] = [:]
            for (atlas, image) in pictures {
                guard let texture = RealityRoomKit.texture(of: image) else { return }
                textures[atlas] = texture
            }
            atlasTextures = textures
            for entity in [root, furtherRoom] { applyAtlases(in: entity) }
            lightmapsOf = time
        }
        guard !Task.isCancelled else { return }
        shown = time
        for name in GalleryRoomManifest.backdrops {
            firstRoom.findEntity(named: name)?.isEnabled = name == look.backdrop
        }
        await rig.apply(look)
    }

    // MARK: Wall pages

    // Turns the rooms into a still wall for a page: the empty room in view, the paintings taken down, and these frames hung on it (they can be moved up and down together).
    func showWall(_ frames: [WallFrame]) {
        slots = []
        clearWall()
        addFurtherRooms(count: 2)
        hideBakedFrames()
        let centerX = GalleryRoomLayout.cameraX(room: 1)
        camera.stopAllAnimations()
        camera.position.x = centerX
        wallEntity.position = .zero
        root.addChild(wallEntity)
        for frame in frames {
            let holder = Entity()
            holder.name = "wall-\(frame.id)"
            holder.position = SIMD3(centerX + frame.center.x, frame.center.y, 0)
            wallPapers[frame.id] = fill(holder, scale: frame.scale, portrait: frame.shape == .portrait, order: Self.wallOrder)
            var size = GalleryRoomLayout.paperSize * frame.scale
            if frame.shape == .portrait { size = SIMD2(size.y, size.x) }
            wallPaperSizes[frame.id] = size
            wallEntity.addChild(holder)
        }
        wallOrder = frames.map(\.id)
    }

    func moveWall(y: Float) {
        wallEntity.position.y = y
    }

    func setPaper(id: String, image: UIImage?) {
        wallPapers[id]?.show(image)
    }

    // One frame brought close to the camera, above the wall and the dim; nil takes it away. `depth` is its distance from the camera in metres.
    func showPopup(_ frame: WallFrame?, depth: Float) {
        for child in Array(popupEntity.children) { child.removeFromParent() }
        popupPaper = nil
        guard let frame else { return }
        let holder = Entity()
        holder.name = "popup-\(frame.id)"
        holder.position = SIMD3(GalleryRoomLayout.cameraX(room: 1) + frame.center.x, frame.center.y,
                                GalleryRoomLayout.cameraDistance - depth - GalleryRoomLayout.frameDepth)
        popupPaper = fill(holder, scale: frame.scale, portrait: frame.shape == .portrait, order: Self.popupOrder)
        popupEntity.addChild(holder)
        if popupEntity.parent == nil { root.addChild(popupEntity) }
    }

    func setPopupPaper(_ image: UIImage?) {
        popupPaper?.show(image)
    }

    // A black veil in front of the wall and its frames, behind the popup frame. RealityKit mixes see-through things before its tone step, which makes a veil look thinner than asked, so it is drawn a little thicker to look as dark as it did before.
    func addDim(opacity: CGFloat) {
        dimEntity.removeFromParent()
        var material = RealityRoomKit.flat(.black)
        material.blending = .transparent(opacity: .init(scale: Self.dimStrength(Float(opacity))))
        material.faceCulling = .none
        material.readsDepth = false
        material.writesDepth = false
        dimEntity.components.set(ModelComponent(mesh: .generatePlane(width: 60, height: 30), materials: [material]))
        dimEntity.components.set(ModelSortGroupComponent(group: Self.floatGroup, order: Self.dimOrder))
        dimEntity.position = SIMD3(GalleryRoomLayout.cameraX(room: 1), GalleryRoomLayout.cameraHeight, 0.5)
        root.addChild(dimEntity)
    }

    func removeDim() {
        dimEntity.removeFromParent()
    }

    static func dimStrength(_ opacity: Float) -> Float {
        1 - pow(1 - min(max(opacity, 0), 1), dimThickening)
    }

    var wallFrameIDs: [String] { wallOrder }

    var wallOffset: Float { wallEntity.position.y }

    var hungCount: Int { slots.count }

    var hasPopup: Bool { !popupEntity.children.isEmpty }

    var hasDim: Bool { dimEntity.parent != nil }

    func hungFrame(_ place: Int) -> Entity? {
        slots.indices.contains(place) ? slots[place].entity : nil
    }

    func hungPaper(_ place: Int) -> GalleryPaper? {
        slots.indices.contains(place) ? slots[place].paper : nil
    }

    func wallFrame(_ id: String) -> Entity? {
        wallEntity.children.first { $0.name == "wall-\(id)" }
    }

    func wallPaper(_ id: String) -> GalleryPaper? {
        wallPapers[id]
    }

    func paperSize(of id: String) -> SIMD2<Float> {
        wallPaperSizes[id] ?? .zero
    }

    private func clearWall() {
        for child in Array(wallEntity.children) { child.removeFromParent() }
        wallEntity.removeFromParent()
        for child in Array(popupEntity.children) { child.removeFromParent() }
        popupEntity.removeFromParent()
        dimEntity.removeFromParent()
        wallPapers = [:]
        wallPaperSizes = [:]
        wallOrder = []
        popupPaper = nil
        wallEntity.position = .zero
    }

    // MARK: Rooms

    // Rooms after the first are copies of the one room module, each with its own frames (hidden until a painting hangs in them).
    private func addFurtherRooms(count: Int) {
        for old in Array(root.children) where old.name == "further-room" { old.removeFromParent() }
        bakedFrames = bakedFrames.filter { $0.key == 0 }
        guard count > 1 else { return }
        for index in 1..<count {
            let holder = Entity()
            holder.name = "further-room"
            holder.position.x = GalleryRoomLayout.roomX(index)
            let copy = furtherRoom.clone(recursive: true)
            bakedFrames[index] = prepareBakedFrames(in: copy)
            holder.addChild(copy)
            root.addChild(holder)
        }
    }

    // MARK: Frames

    // The frames the designer put in a room file, in the order of their slots' names: each gets its own paper (not lit, turned the right way round), the app's wood and the soft shadow, and stays hidden until a painting hangs in it.
    private func prepareBakedFrames(in room: Entity) -> [BakedFrame] {
        var slotEntities: [Entity] = []
        RealityRoomKit.visit(room) { if $0.name.hasPrefix("Slot_") { slotEntities.append($0) } }
        return slotEntities.sorted { $0.name < $1.name }.enumerated().compactMap { index, slot in
            guard let frame = slot.children.first(where: { $0.name.hasPrefix("Frame_") }) else { return nil }
            frame.isEnabled = false
            let paper = GalleryPaper(mirrored: true)
            for model in RealityRoomKit.models(in: frame) {
                if model.name.hasPrefix("FrameShadow") {
                    guard let slotShadow else {
                        model.isEnabled = false
                        continue
                    }
                    RealityRoomKit.setMaterial(slotShadow, on: model)
                    model.parent?.position.y += Float(index) * Self.shadowDepthStep / GalleryRoomLayout.galleryScale
                } else if model.name.hasPrefix("FrameMesh") {
                    RealityRoomKit.setMaterial(Self.slotWood, on: model)
                } else if model.name.hasPrefix("ArtworkMesh") {
                    paper.cover(model)
                }
            }
            return BakedFrame(entity: frame, paper: paper)
        }
    }

    private func hideBakedFrames() {
        for frames in bakedFrames.values { frames.forEach { $0.entity.isEnabled = false } }
    }

    private func bakedFrame(place: Int) -> BakedFrame {
        let (room, slot) = GalleryRoomLayout.roomSlot(place: place)
        if let frames = bakedFrames[room], frames.indices.contains(slot) { return frames[slot] }
        Self.log.error("room \(room) has no frame for slot \(slot)")
        return BakedFrame(entity: Entity(), paper: GalleryPaper())
    }

    private static func hasLightmaps(_ look: RoomLook) -> Bool {
        let missing = look.lightmaps.values.filter { BakedRoomKit.url(for: $0, folder: folder) == nil }
        if !missing.isEmpty { log.error("no baked pictures for \(missing.joined(separator: ", ")); keeping the ones that show") }
        return missing.isEmpty
    }

    // Puts a frame, its shadow and blank paper into a holder, `scale` times the gallery frame, wide or tall (a tall frame's shadow still falls below it, not to its side); gives back its paper. With an `order` the frame is drawn over everything at a lower order, the floor included, so it can float off the bottom of the screen.
    private func fill(_ holder: Entity, scale: Float, portrait: Bool, order: Int32? = nil) -> GalleryPaper {
        let template = frameTemplate.clone(recursive: true)
        template.orientation = simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
        let depthShare = order == nil ? 1 : GalleryRoomLayout.wallDepthShare(scale: scale)
        template.scale = Self.frameScaling(scale, depthShare: depthShare)
        let pushOut = GalleryRoomLayout.frameDepth * (1 - depthShare)
        if portrait {
            let body = Entity()
            body.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            body.position = SIMD3(0, 0, pushOut)
            body.addChild(template)
            holder.addChild(body)
            addTallShadow(to: holder, hiding: template, scale: scale)
        } else {
            template.position = SIMD3(0, 0, pushOut)
            holder.addChild(template)
        }
        let paper = GalleryPaper()
        for model in RealityRoomKit.models(in: template) {
            if model.name == "FrameMesh" { RealityRoomKit.setMaterial(order == nil ? Self.slotWood : Self.floating(Self.slotWood), on: model) }
            if model.name == "ArtworkMesh" { paper.cover(model) }
        }
        if let order {
            paper.float()
            for model in RealityRoomKit.models(in: holder) where model.isEnabled {
                let isShadow = model.name == "Painting_Shadow"
                model.components.set(ModelSortGroupComponent(group: Self.floatGroup, order: order + (isShadow ? 0 : 1)))
                if isShadow, let material = model.model?.materials.first as? UnlitMaterial {
                    RealityRoomKit.setMaterial(Self.floating(material), on: model)
                }
            }
        }
        return paper
    }

    // A tall frame is the wide one turned on its side, and its shadow would turn with it and fall to the side. So the turned shadow is hidden, and a second shadow that is not turned is stretched to the tall frame: it keeps the same soft edge around the frame and the same drop below it as a wide frame's.
    private func addTallShadow(to holder: Entity, hiding turned: Entity, scale: Float) {
        let wrap = Entity()
        let flat = frameTemplate.clone(recursive: true)
        flat.orientation = simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
        flat.scale = Self.frameScaling(scale)
        wrap.addChild(flat)
        holder.addChild(wrap)

        var shadow: Entity?
        for model in RealityRoomKit.models(in: flat) {
            if model.name == "Painting_Shadow" { shadow = model } else { model.isEnabled = false }
        }
        for model in RealityRoomKit.models(in: turned) where model.name == "Painting_Shadow" { model.isEnabled = false }
        guard let shadow else { return }
        let bounds = shadow.visualBounds(relativeTo: holder)
        let box = (low: SIMD2(bounds.min.x, bounds.min.y), high: SIMD2(bounds.max.x, bounds.max.y))

        let edge = GalleryRoomLayout.frameEdge * GalleryRoomLayout.frameScale * scale
        let wide = GalleryRoomLayout.paperSize * scale + SIMD2(repeating: 2 * edge)
        let tall = SIMD2(wide.y, wide.x)
        let marginLow = -wide / 2 - box.low
        let marginHigh = box.high - wide / 2
        let target = (low: -tall / 2 - marginLow, high: tall / 2 + marginHigh)
        let from = box.high - box.low, to = target.high - target.low
        let stretch = SIMD2(to.x / from.x, to.y / from.y)
        wrap.scale = SIMD3(stretch.x, stretch.y, 1)
        let move = (target.low + target.high) / 2 - stretch * (box.low + box.high) / 2
        wrap.position = SIMD3(move.x, move.y, 0)
    }

    private static func floating(_ material: UnlitMaterial) -> UnlitMaterial {
        var copy = material
        copy.readsDepth = false
        copy.writesDepth = false
        if case .opaque = copy.blending { copy.blending = .transparent(opacity: 1.0) }
        return copy
    }

    // The bee is moved up and out from the wall; its flight is played on the bee itself afterwards, since the room's own animation no longer finds it at its new place.
    private func liftBee() {
        guard let parent = firstRoom.findEntity(named: "Room_01_Root_Dyn"),
              let bee = parent.children.first(where: { $0.name == "Bee_Armature" }) else { return }
        let holder = Entity()
        holder.name = "bee-lift"
        holder.position = Self.beeLift
        parent.addChild(holder)
        holder.addChild(bee)
    }

    // The room file has the aquarium glass and water as solid (the see-through part of the material is lost in the export), so the glass is hidden and the water and bubbles are made see-through here.
    private func prepareAquarium() {
        firstRoom.findEntity(named: "Aquarium_Glass")?.isEnabled = false
        firstRoom.findEntity(named: "Aquarium_Root_Dyn")?.children
            .first(where: { $0.name == "Aquarium_Water" })?.scale.z *= Self.waterRise
        for model in RealityRoomKit.models(in: firstRoom) {
            if model.name.hasPrefix("Aquarium_Water") { model.components.set(OpacityComponent(opacity: 0.4)) }
            if model.name.hasPrefix("Bubble") { model.components.set(OpacityComponent(opacity: 0.7)) }
        }
    }

    private static func frameScaling(_ scale: Float, depthShare: Float = 1) -> SIMD3<Float> {
        let side = GalleryRoomLayout.frameScale * scale
        return SIMD3(side, GalleryRoomLayout.frameScale * depthShare, side)
    }

    private static func shadowMaterial(_ shadow: TextureResource, opacity: Float = 1) -> UnlitMaterial {
        var material = RealityRoomKit.flat(.black)
        var alpha = RealityRoomKit.texture(shadow, clamp: true)
        alpha.swizzle = MTLTextureSwizzleChannels(red: .alpha, green: .alpha, blue: .alpha, alpha: .alpha)
        material.blending = .transparent(opacity: .init(scale: opacity, texture: alpha))
        material.writesDepth = false
        material.faceCulling = .none
        return material
    }

    // The wall pages' frame has no shadow, so the designer's shadow picture is hung behind it the same way as in the room files: at the same size and drop, so it falls below the frame.
    private func prepareFrame() {
        guard let slotShadow else { return }
        let shadow = ModelEntity(mesh: .generatePlane(width: Self.shadowSize.x, height: Self.shadowSize.y), materials: [slotShadow])
        shadow.name = "Painting_Shadow"
        shadow.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        shadow.position = SIMD3(0, -Self.shadowGap, -Self.shadowDrop)
        frameTemplate.addChild(shadow)
    }

    // Loads the pictures of the paintings in the rooms next to the one in view and lets go of the rest, so many paintings stay light on memory.
    private func loadPictures() {
        let slides = GallerySlides(paintingCount: slots.count)
        for place in slots.indices {
            let wanted = abs(slides.slide(containing: place) - room) <= 1
            guard wanted != slots[place].loaded else { continue }
            slots[place].loaded = wanted
            slots[place].generation += 1
            let generation = slots[place].generation
            let id = slots[place].id
            guard wanted else {
                slots[place].paper.show(nil)
                continue
            }
            guard let thumbnails else { continue }
            Task { [weak self, thumbnails] in
                let image = await thumbnails.image(for: id, maxPixels: GalleryThumbnails.gridPixels)
                guard let self, let image, self.slots.indices.contains(place), self.slots[place].id == id,
                      self.slots[place].generation == generation else { return }
                self.slots[place].paper.show(image)
            }
        }
    }

    // MARK: Scene

    // The baked room meshes show their pictures flat, with no light; each is marked with its picture's name so a new time of day can swap it.
    private func prepareBakedMaterials(in room: Entity) {
        for model in RealityRoomKit.models(in: room) {
            guard var materials = model.model?.materials else { continue }
            var atlas: String?
            var indices: [Int] = []
            for (index, material) in materials.enumerated() {
                guard let name = material.name, name.hasPrefix("LM_") else { continue }
                materials[index] = RealityRoomKit.flat(from: material, clamp: true)
                atlas = String(name.dropFirst(3))
                indices.append(index)
            }
            guard let atlas else { continue }
            model.model?.materials = materials
            model.components.set(BakedAtlasComponent(atlas: atlas, indices: indices))
        }
    }

    private func applyAtlases(in entity: Entity) {
        for model in RealityRoomKit.models(in: entity) {
            guard let mark = model.components[BakedAtlasComponent.self], let texture = atlasTextures[mark.atlas],
                  var materials = model.model?.materials else { continue }
            for index in mark.indices where materials.indices.contains(index) {
                materials[index] = RealityRoomKit.flat(texture: RealityRoomKit.texture(texture, clamp: true))
            }
            model.model?.materials = materials
        }
    }

    // The sky pictures sit behind the window wall, and from the camera's side the window shows more sky to the left than the picture reaches (a black strip), so each picture is made bigger around its middle.
    private func prepareBackdrops() {
        for name in GalleryRoomManifest.backdrops {
            guard let backdrop = firstRoom.findEntity(named: name), let parent = backdrop.parent else { continue }
            for model in RealityRoomKit.models(in: backdrop) {
                let materials = model.model?.materials ?? []
                model.model?.materials = materials.map { RealityRoomKit.flat(from: $0) }
            }
            let middle = backdrop.visualBounds(relativeTo: parent).center
            backdrop.position = middle + (backdrop.position - middle) * Self.backdropGrowth
            backdrop.scale *= Self.backdropGrowth
        }
    }

    // Meshes that keep the room file's own lit material (the animals, the water), as opposed to the flat baked and paper ones.
    private static func isLit(_ model: ModelEntity) -> Bool {
        model.model?.materials.contains { $0 is PhysicallyBasedMaterial } == true
    }

    private static func removeCameras(in room: Entity) {
        var cameras: [Entity] = []
        RealityRoomKit.visit(room) { if $0.components[PerspectiveCameraComponent.self] != nil { cameras.append($0) } }
        cameras.forEach { $0.removeFromParent() }
    }

    // The same pose in every room, seeing the whole width of the room whatever the shape of the iPad.
    private func buildCamera() {
        camera.name = "gallery-camera"
        camera.components.set(PerspectiveCameraComponent(near: 0.5, far: 60, fieldOfViewInDegrees: Float(GalleryRoomLayout.horizontalFOV),
                                                         fieldOfViewOrientation: .horizontal))
        camera.position = SIMD3(GalleryRoomLayout.cameraX(room: 0), GalleryRoomLayout.cameraHeight, GalleryRoomLayout.cameraDistance)
        root.addChild(camera)
    }
}
