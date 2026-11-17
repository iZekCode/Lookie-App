//
//  GalleryRoom.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import SceneKit
import UIKit

// The gallery as one row of baked 3D rooms, the same world as the home room: the first room has the window and the animals (and two frames), every room after it is the same room with four frames, side by side. The frames are part of the designer's room files, one for each named slot (Slot_R1_00, Slot_R2_00 and so on); a frame shows only when a painting hangs in it, and the camera slides from room to room. The light is baked into pictures, so the rooms only swap those pictures and the sky for the time of day.
@MainActor
final class GalleryRoom {
    let scene: SCNScene
    let cameraNode = SCNNode()

    private struct Slot {
        let id: Painting.ID
        let node: SCNNode
        let material: SCNMaterial
        let baseScale: SCNVector3
        var loaded = false
        var generation = 0
    }

    // A frame from a room file: the whole frame (wood, paper and shadow) and the material of its paper.
    private struct BakedFrame {
        let node: SCNNode
        let paper: SCNMaterial
    }

    private let manifest: GalleryRoomManifest
    private var thumbnails: GalleryThumbnails?
    private let rig: RoomLightRig
    private let furtherRoom: SCNNode
    private let frameTemplate: SCNNode
    private let woodMaterial: SCNMaterial
    private let slotShadow: SCNMaterial?
    private let wallShadow: SCNMaterial?
    private let wallNode = SCNNode()
    private let popupNode = SCNNode()
    private let dimNode = SCNNode()
    private var wallMaterials: [String: SCNMaterial] = [:]
    private var wallPapers: [String: SIMD2<Float>] = [:]
    private var wallOrder: [String] = []
    private var popupMaterial: SCNMaterial?
    private var tinted: [SCNMaterial] = []
    private var tint = GalleryRoomManifest.frameTint(for: GalleryRoomManifest.embeddedTime)
    private var materialsByAtlas: [String: [SCNMaterial]] = [:]
    private var slots: [Slot] = []
    private var bakedFrames: [Int: [BakedFrame]] = [:]
    private var lightmapsOf: TimeOfDay? = GalleryRoomManifest.embeddedTime
    private var shown: TimeOfDay?
    private var room = 0

    private static let folder = "gallery-room"
    private static let wallOrder = 100
    private static let dimOrder = 500
    private static let popupOrder = 1000
    private static let backdropGrowth: Float = 1.5
    private static let shadowShrink: Float = 0.78
    private static let shadowDepthStep: Float = 0.001
    private static let waterRise: Float = 1.15
    private static let beeLift = SIMD3<Float>(0, -0.25, 0.6)
    private static let slotShadowOpacity: CGFloat = 0.30
    // The designer's frames and paintings are not lit and not tinted by the time of day (their handoff says the artwork stays bright from morning to night): the wood is the designer's Frame_Wood_001 colour, the paper shows the painting as it is.
    private static let slotWood: SCNMaterial = {
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.diffuse.contents = UIColor(red: 0.58, green: 0.38, blue: 0.19, alpha: 1)
        return material
    }()
    // The designer's frame hangs its paper the other way round, so a picture comes out left to right unless it is turned back.
    private static let mirror = SCNMatrix4Mult(SCNMatrix4MakeScale(-1, 1, 1), SCNMatrix4MakeTranslation(1, 0, 0))
    // The soft shadow behind a frame before it is shrunk: its size, how far it hangs below the middle of the frame, and how far it sits off the wall.
    private static let shadowSize = SIMD2<Float>(2.52, 1.872)
    private static let shadowDrop: Float = 0.063
    private static let shadowGap: Float = 0.0054
    private static let blankPaper = UIColor(red: 0.95, green: 0.93, blue: 0.88, alpha: 1)
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "GalleryRoom")

    // The three room files, the shadow picture and the manifest, read away from the main thread; nil when one is missing or cannot be read.
    static func load() async -> GalleryRoom? {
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
        async let first = BakedRoomKit.loadScene(firstURL, log: log)
        async let module = BakedRoomKit.loadScene(moduleURL, log: log)
        async let frame = BakedRoomKit.loadScene(frameURL, log: log)
        guard let first = await first, let module = await module, let frame = await frame,
              let template = frame.rootNode.childNode(withName: "ArtFrame", recursively: true),
              let moduleRoot = module.rootNode.childNode(withName: "root", recursively: false) else {
            log.error("a gallery room file has no room in it")
            return nil
        }
        let shadow = BakedRoomKit.url(for: "shadow_soft.png", folder: folder).flatMap { UIImage(contentsOfFile: $0.path) }
        let frameShadow = BakedRoomKit.url(for: "frame_shadow.png", folder: folder).flatMap { UIImage(contentsOfFile: $0.path) }
        return GalleryRoom(scene: first, moduleRoot: moduleRoot, frameTemplate: template, shadow: shadow, frameShadow: frameShadow, manifest: manifest)
    }

    private init(scene: SCNScene, moduleRoot: SCNNode, frameTemplate: SCNNode, shadow: UIImage?, frameShadow: UIImage?, manifest: GalleryRoomManifest) {
        self.scene = scene
        self.manifest = manifest
        self.frameTemplate = frameTemplate
        furtherRoom = moduleRoot
        slotShadow = frameShadow.map { Self.shadowMaterial($0, opacity: Self.slotShadowOpacity) }
        wallShadow = shadow.map { Self.shadowMaterial($0) }
        woodMaterial = Self.wood(of: frameTemplate)
        woodMaterial.lightingModel = .lambert
        tinted = [woodMaterial]
        rig = RoomLightRig(in: scene.rootNode)
        for root in [scene.rootNode, moduleRoot] { root.enumerateHierarchy { node, _ in node.camera = nil } }
        scene.background.contents = UIColor.black
        stopSkeletons()
        BakedRoomKit.loopAnimations(in: scene.rootNode)
        prepareBakedMaterials(in: scene.rootNode)
        prepareBakedMaterials(in: moduleRoot)
        prepareBackdrops()
        prepareAquarium()
        liftBee()
        prepareFrame()
        bakedFrames[0] = prepareBakedFrames(in: scene.rootNode)
        buildCamera()
    }

    // The page that shows the rooms gives them its source of painting pictures each time it opens.
    func attach(thumbnails: GalleryThumbnails) {
        self.thumbnails = thumbnails
    }

    // Hangs these paintings (newest first) in the frames, building as many rooms as they need; replaces what hung before. A frame without a painting stays hidden.
    func hang(_ ids: [Painting.ID]) {
        clearWall()
        tinted = [woodMaterial]
        let roomCount = GallerySlides(paintingCount: ids.count).slideCount
        addFurtherRooms(count: roomCount)
        hideBakedFrames()
        slots = ids.enumerated().map { place, id in
            let frame = bakedFrame(place: place)
            frame.node.isHidden = false
            frame.paper.diffuse.contents = Self.blankPaper
            return Slot(id: id, node: frame.node, material: frame.paper, baseScale: frame.node.scale)
        }
        loadPictures()
    }

    // Sets the camera height for the shape of the screen, so the top of the view stays on the wall.
    func layout(aspect: Float) {
        cameraNode.position.y = GalleryRoomLayout.cameraHeight(aspect: aspect)
    }

    // Slides the camera to a room; jumps there when not animated.
    func focus(room: Int, animated: Bool) {
        self.room = room
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.6 : 0
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        cameraNode.position.x = GalleryRoomLayout.cameraX(room: room)
        SCNTransaction.commit()
        loadPictures()
    }

    // The animals and the frames cheer the new painting: it pops out a little and springs back.
    func cheer(place: Int) {
        guard slots.indices.contains(place) else { return }
        let node = slots[place].node
        let base = slots[place].baseScale
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0
        node.scale = SCNVector3(base.x * 1.18, base.y * 1.18, base.z * 1.18)
        SCNTransaction.commit()
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.5
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.2, 1.6, 0.4, 1)
        node.scale = base
        SCNTransaction.commit()
    }

    // Shows the rooms for a time of day: swaps the baked pictures when they differ, then the sky and the light for the animals and frames. Does nothing when they already show it.
    func show(_ time: TimeOfDay, animated: Bool) async {
        guard time != shown else { return }
        let look = manifest.look(for: time)
        if time != lightmapsOf, Self.hasLightmaps(look) {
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
        for name in GalleryRoomManifest.backdrops {
            scene.rootNode.childNode(withName: name, recursively: true)?.isHidden = name != look.backdrop
        }
        rig.apply(look)
        tint = GalleryRoomManifest.frameTint(for: time)
        for material in tinted { material.multiply.contents = Self.color(tint) }
        SCNTransaction.commit()
    }

    // MARK: Wall pages

    // Turns the rooms into a still wall for a page: the empty room in view, the paintings taken down, and these frames hung on it (they can be moved up and down together).
    func showWall(_ frames: [WallFrame]) {
        slots = []
        clearWall()
        addFurtherRooms(count: 2)
        hideBakedFrames()
        let centerX = GalleryRoomLayout.cameraX(room: 1)
        cameraNode.position.x = centerX
        tinted = [woodMaterial]
        wallNode.position = SCNVector3Zero
        scene.rootNode.addChildNode(wallNode)
        for frame in frames {
            let holder = SCNNode()
            holder.name = "wall-\(frame.id)"
            holder.simdPosition = SIMD3(centerX + frame.center.x, frame.center.y, 0)
            wallMaterials[frame.id] = fill(holder, scale: frame.scale, portrait: frame.shape == .portrait, order: Self.wallOrder)
            wallPapers[frame.id] = GalleryRoomLayout.paperSize * frame.scale
            if frame.shape == .portrait { wallPapers[frame.id] = SIMD2(wallPapers[frame.id]!.y, wallPapers[frame.id]!.x) }
            wallNode.addChildNode(holder)
        }
        wallOrder = frames.map(\.id)
    }

    // Moves every wall frame up by this many metres, for scrolling.
    func moveWall(y: Float) {
        wallNode.position.y = y
    }

    // Puts a picture on a wall frame's paper; nil leaves it blank.
    func setPaper(id: String, image: UIImage?) {
        wallMaterials[id]?.diffuse.contents = image ?? Self.blankPaper
    }

    // One frame brought close to the camera, above the wall and the dim; nil takes it away. `depth` is its distance from the camera in metres.
    func showPopup(_ frame: WallFrame?, depth: Float) {
        popupNode.childNodes.forEach { $0.removeFromParentNode() }
        popupMaterial = nil
        guard let frame else { return }
        let holder = SCNNode()
        holder.name = "popup-\(frame.id)"
        holder.simdPosition = SIMD3(GalleryRoomLayout.cameraX(room: 1) + frame.center.x, frame.center.y,
                                    GalleryRoomLayout.cameraDistance - depth - GalleryRoomLayout.frameDepth)
        popupMaterial = fill(holder, scale: frame.scale, portrait: frame.shape == .portrait, order: Self.popupOrder)
        popupNode.addChildNode(holder)
        if popupNode.parent == nil { scene.rootNode.addChildNode(popupNode) }
    }

    func setPopupPaper(_ image: UIImage?) {
        popupMaterial?.diffuse.contents = image ?? Self.blankPaper
    }

    // A black veil in front of the wall and its frames, behind the popup frame.
    func addDim(opacity: CGFloat) {
        dimNode.removeFromParentNode()
        let plane = SCNPlane(width: 60, height: 30)
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.diffuse.contents = UIColor.black
        material.transparency = opacity
        material.isDoubleSided = true
        material.writesToDepthBuffer = false
        material.readsFromDepthBuffer = false
        plane.materials = [material]
        dimNode.geometry = plane
        dimNode.renderingOrder = Self.dimOrder
        dimNode.simdPosition = SIMD3(GalleryRoomLayout.cameraX(room: 1), GalleryRoomLayout.cameraHeight, 0.5)
        scene.rootNode.addChildNode(dimNode)
    }

    func removeDim() {
        dimNode.removeFromParentNode()
    }

    var wallFrameIDs: [String] { wallOrder }

    var wallOffset: Float { wallNode.position.y }

    var hungCount: Int { slots.count }

    var hasPopup: Bool { !popupNode.childNodes.isEmpty }

    func hungFrameNode(_ place: Int) -> SCNNode? {
        slots.indices.contains(place) ? slots[place].node : nil
    }

    func wallFrameNode(_ id: String) -> SCNNode? {
        wallNode.childNode(withName: "wall-\(id)", recursively: false)
    }

    func paperSize(of id: String) -> SIMD2<Float> {
        wallPapers[id] ?? .zero
    }

    private func clearWall() {
        wallNode.childNodes.forEach { $0.removeFromParentNode() }
        wallNode.removeFromParentNode()
        popupNode.childNodes.forEach { $0.removeFromParentNode() }
        popupNode.removeFromParentNode()
        dimNode.removeFromParentNode()
        wallMaterials = [:]
        wallPapers = [:]
        wallOrder = []
        popupMaterial = nil
        wallNode.position = SCNVector3Zero
    }

    // MARK: Rooms

    // Rooms after the first are copies of the one room module, each with its own frames (hidden until a painting hangs in them).
    private func addFurtherRooms(count: Int) {
        for old in scene.rootNode.childNodes where old.name == "further-room" { old.removeFromParentNode() }
        bakedFrames = bakedFrames.filter { $0.key == 0 }
        guard count > 1 else { return }
        for index in 1..<count {
            let holder = SCNNode()
            holder.name = "further-room"
            holder.position.x = GalleryRoomLayout.roomX(index)
            let copy = furtherRoom.clone()
            bakedFrames[index] = prepareBakedFrames(in: copy)
            holder.addChildNode(copy)
            scene.rootNode.addChildNode(holder)
        }
    }

    // MARK: Frames

    // The frames the designer put in a room file, in the order of their slots' names: each gets its own paper (not lit, turned the right way round), the app's wood and the soft shadow, and stays hidden until a painting hangs in it.
    private func prepareBakedFrames(in root: SCNNode) -> [BakedFrame] {
        let slotNodes = root.childNodes { node, _ in node.name?.hasPrefix("Slot_") == true }
        return slotNodes.sorted { ($0.name ?? "") < ($1.name ?? "") }.enumerated().compactMap { index, slot in
            guard let frame = slot.childNodes.first(where: { $0.name?.hasPrefix("Frame_") == true }) else { return nil }
            frame.isHidden = true
            let paper = SCNMaterial()
            Self.makeFlatTinted(paper)
            paper.isDoubleSided = true
            paper.diffuse.contents = Self.blankPaper
            paper.diffuse.contentsTransform = Self.mirror
            frame.enumerateHierarchy { node, _ in
                guard let name = node.name else { return }
                if name.hasPrefix("FrameShadow") {
                    guard let slotShadow else {
                        node.isHidden = true
                        return
                    }
                    setMaterial(slotShadow, on: node)
                    // Neighbouring shadows lie on the same plane and would draw as a stepped box, so each slot's shadow comes 1 mm further out of the wall than the one before (shadow_depth_offset_m in the handoff); the frame's own space is turned and scaled, so the step is turned and divided by the scale.
                    node.parent?.simdPosition.y += Float(index) * Self.shadowDepthStep / GalleryRoomLayout.galleryScale
                } else if name.hasPrefix("FrameMesh") {
                    setMaterial(Self.slotWood, on: node)
                } else if name.hasPrefix("ArtworkMesh") {
                    setMaterial(paper, on: node)
                }
            }
            return BakedFrame(node: frame, paper: paper)
        }
    }

    // The room's copies share their meshes, so a frame gets its own mesh before it gets its own material.
    private func setMaterial(_ material: SCNMaterial, on node: SCNNode) {
        guard let geometry = node.geometry?.copy() as? SCNGeometry else { return }
        geometry.materials = [material]
        node.geometry = geometry
    }

    private func hideBakedFrames() {
        for frames in bakedFrames.values { frames.forEach { $0.node.isHidden = true } }
    }

    // The frame a place in the painting row hangs in.
    private func bakedFrame(place: Int) -> BakedFrame {
        let (room, slot) = GalleryRoomLayout.roomSlot(place: place)
        if let frames = bakedFrames[room], frames.indices.contains(slot) { return frames[slot] }
        Self.log.error("room \(room) has no frame for slot \(slot)")
        return BakedFrame(node: SCNNode(), paper: SCNMaterial())
    }

    // Whether every baked picture of a look is in the app, so a time of day whose pictures were not delivered keeps the ones that show.
    private static func hasLightmaps(_ look: RoomLook) -> Bool {
        let missing = look.lightmaps.values.filter { BakedRoomKit.url(for: $0, folder: folder) == nil }
        if !missing.isEmpty { log.error("no baked pictures for \(missing.joined(separator: ", ")); keeping the ones that show") }
        return missing.isEmpty
    }

    // Puts a frame, its shadow and blank paper into a holder, `scale` times the gallery frame, wide or tall (a tall frame's shadow still falls below it, not to its side); gives back the paper's material. With an `order` the frame is drawn over everything at a lower order, the floor included, so it can float off the bottom of the screen.
    private func fill(_ holder: SCNNode, scale: Float, portrait: Bool, order: Int? = nil) -> SCNMaterial {
        let template = frameTemplate.clone()
        template.simdEulerAngles = SIMD3(-.pi / 2, 0, 0)
        let depthShare = order == nil ? 1 : GalleryRoomLayout.wallDepthShare(scale: scale)
        template.simdScale = Self.frameScaling(scale, depthShare: depthShare)
        // The front edge stays where the page's layout expects it, so only the part behind it gets shallower.
        let pushOut = GalleryRoomLayout.frameDepth * (1 - depthShare)
        if portrait {
            let body = SCNNode()
            body.simdEulerAngles = SIMD3(0, 0, .pi / 2)
            body.simdPosition = SIMD3(0, 0, pushOut)
            body.addChildNode(template)
            holder.addChildNode(body)
            addTallShadow(to: holder, hiding: template, scale: scale)
        } else {
            template.simdPosition = SIMD3(0, 0, pushOut)
            holder.addChildNode(template)
        }
        let wood = order == nil ? woodMaterial : floating(woodMaterial, tinted: true)
        template.enumerateHierarchy { node, _ in
            guard node.name == "FrameMesh", let geometry = node.geometry?.copy() as? SCNGeometry else { return }
            geometry.materials = [wood]
            node.geometry = geometry
        }

        let material = SCNMaterial()
        Self.makeFlatTinted(material)
        material.diffuse.contents = Self.blankPaper
        material.multiply.contents = Self.color(tint)
        tinted.append(material)
        template.enumerateHierarchy { node, _ in
            guard node.name == "ArtworkMesh", let geometry = node.geometry?.copy() as? SCNGeometry else { return }
            geometry.materials = [material]
            node.geometry = geometry
        }
        if let order {
            material.readsFromDepthBuffer = false
            material.writesToDepthBuffer = false
            holder.enumerateHierarchy { node, _ in
                guard let geometry = node.geometry else { return }
                let isShadow = node.name == "Painting_Shadow"
                node.renderingOrder = order + (isShadow ? 0 : 1)
                if isShadow, let copy = geometry.copy() as? SCNGeometry {
                    copy.materials = copy.materials.map { floating($0, tinted: false) }
                    node.geometry = copy
                }
            }
        }
        return material
    }

    // A tall frame is the wide one turned on its side, and its shadow would turn with it and fall to the side. So the turned shadow is hidden, and a second shadow that is not turned is stretched to the tall frame: it keeps the same soft edge around the frame and the same drop below it as a wide frame's.
    private func addTallShadow(to holder: SCNNode, hiding turned: SCNNode, scale: Float) {
        let wrap = SCNNode()
        let flat = frameTemplate.clone()
        flat.simdEulerAngles = SIMD3(-.pi / 2, 0, 0)
        flat.simdScale = Self.frameScaling(scale)
        wrap.addChildNode(flat)
        holder.addChildNode(wrap)

        var box: (low: SIMD2<Float>, high: SIMD2<Float>)?
        flat.enumerateHierarchy { node, _ in
            if node.name != "Painting_Shadow" {
                if node.geometry != nil { node.isHidden = true }
                return
            }
            guard node.geometry != nil else { return }
            let (low, high) = node.boundingBox
            for x in [low.x, high.x] {
                for y in [low.y, high.y] {
                    for z in [low.z, high.z] {
                        let spot = node.convertPosition(SCNVector3(x, y, z), to: holder)
                        let point = SIMD2(spot.x, spot.y)
                        box = box.map { (min($0.low, point), max($0.high, point)) } ?? (point, point)
                    }
                }
            }
        }
        turned.enumerateHierarchy { node, _ in
            if node.name == "Painting_Shadow" { node.isHidden = true }
        }
        guard let box else { return }

        let edge = GalleryRoomLayout.frameEdge * GalleryRoomLayout.frameScale * scale
        let wide = GalleryRoomLayout.paperSize * scale + SIMD2(repeating: 2 * edge)
        let tall = SIMD2(wide.y, wide.x)
        let marginLow = -wide / 2 - box.low
        let marginHigh = box.high - wide / 2
        let target = (low: -tall / 2 - marginLow, high: tall / 2 + marginHigh)
        let from = box.high - box.low, to = target.high - target.low
        let stretch = SIMD2(to.x / from.x, to.y / from.y)
        wrap.simdScale = SIMD3(stretch.x, stretch.y, 1)
        let move = (target.low + target.high) / 2 - stretch * (box.low + box.high) / 2
        wrap.simdPosition = SIMD3(move.x, move.y, 0)
    }

    // A copy of a material that ignores the depth buffer; a tinted one follows the time of day like the frames do.
    private func floating(_ material: SCNMaterial, tinted follows: Bool) -> SCNMaterial {
        let copy = (material.copy() as? SCNMaterial) ?? SCNMaterial()
        copy.readsFromDepthBuffer = false
        copy.writesToDepthBuffer = false
        if follows {
            copy.multiply.contents = Self.color(tint)
            tinted.append(copy)
        }
        return copy
    }

    // The snail and the ladybug are skinned with USD skeletons, which SceneKit plays wrong (they tumble and float out of the aquarium and off the table). Their parts stay as they were modelled and still follow their path, which is a plain animation on the rig node; only the small crawling motion is lost.
    private func stopSkeletons() {
        scene.rootNode.enumerateHierarchy { node, _ in
            for key in node.animationKeys where key.hasPrefix("/root/") { node.removeAnimation(forKey: key) }
            if node.skinner != nil { node.skinner = nil }
        }
    }

    // The bee's path goes in and out of the wall in some frames, and it flies lower than the window. Its whole path is moved forward and up, into the air in front of the window (the offset is in the room file's own directions: x right, y into the wall, z up).
    private func liftBee() {
        guard let parent = scene.rootNode.childNode(withName: "Room_01_Root_Dyn", recursively: true),
              let bee = parent.childNode(withName: "Bee_Armature", recursively: false) else { return }
        let holder = SCNNode()
        holder.name = "bee-lift"
        holder.simdPosition = Self.beeLift
        parent.addChildNode(holder)
        holder.addChildNode(bee)
    }

    // The room file has the aquarium glass and water as solid (the see-through part of the material is lost in the export), so the glass is hidden and the water and bubbles are made see-through here.
    private func prepareAquarium() {
        scene.rootNode.childNode(withName: "Aquarium_Glass", recursively: true)?.isHidden = true
        // With the glass hidden the water stops a little short of the baked lid, which then looks like it floats; the water is made taller so its top meets the lid.
        scene.rootNode.childNode(withName: "Aquarium_Root_Dyn", recursively: true)?
            .childNode(withName: "Aquarium_Water", recursively: false)?.simdScale.z *= Self.waterRise
        scene.rootNode.enumerateHierarchy { node, _ in
            guard node.geometry != nil, let name = node.name else { return }
            if name.hasPrefix("Aquarium_Water") { node.opacity = 0.4 }
            if name.hasPrefix("Bubble") { node.opacity = 0.7 }
        }
    }

    // A bigger frame grows wider and taller but stays as deep as the designer made it (a wall frame smaller than the review one gets shallower, by `depthShare`); grown in every direction, a big frame is so deep that its sloped edge shows as dark and light bands.
    private static func frameScaling(_ scale: Float, depthShare: Float = 1) -> SIMD3<Float> {
        let side = GalleryRoomLayout.frameScale * scale
        return SIMD3(side, GalleryRoomLayout.frameScale * depthShare, side)
    }

    private static func wood(of template: SCNNode) -> SCNMaterial {
        var found: SCNMaterial?
        template.enumerateHierarchy { node, _ in
            if node.name == "FrameMesh", found == nil, let material = node.geometry?.materials.first { found = material }
        }
        return (found?.copy() as? SCNMaterial) ?? SCNMaterial()
    }

    // Frames and paintings ignore the room's SceneKit lights, which cannot match the baked light; a colour multiplied over them sets their brightness for the time of day.
    private static func makeFlatTinted(_ material: SCNMaterial) {
        material.lightingModel = .constant
        material.diffuse.mipFilter = .linear
    }

    private static func color(_ c: SIMD3<Double>) -> UIColor {
        UIColor(red: c.x, green: c.y, blue: c.z, alpha: 1)
    }

    // The soft see-through picture of a frame's shadow: not lit. (The room files carry the shadow's shape but not its picture.)
    private static func shadowMaterial(_ shadow: UIImage, opacity: CGFloat = 1) -> SCNMaterial {
        let material = SCNMaterial()
        material.transparency = opacity
        material.diffuse.contents = shadow
        material.lightingModel = .constant
        material.writesToDepthBuffer = false
        material.isDoubleSided = true
        return material
    }

    // The wall pages' frame has no shadow, so the soft picture is hung behind it: a little smaller than drawn so it hugs the frame, and lower than the frame so it falls below it.
    private func prepareFrame() {
        guard let wallShadow else { return }
        let size = Self.shadowSize * Self.shadowShrink
        let material = wallShadow
        let plane = SCNPlane(width: CGFloat(size.x), height: CGFloat(size.y))
        plane.materials = [material]
        let node = SCNNode(geometry: plane)
        node.name = "Painting_Shadow"
        node.castsShadow = false
        node.simdEulerAngles = SIMD3(.pi / 2, 0, 0)
        node.simdPosition = SIMD3(0, -Self.shadowGap, -Self.shadowDrop * Self.shadowShrink)
        frameTemplate.addChildNode(node)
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
                slots[place].material.diffuse.contents = Self.blankPaper
                continue
            }
            guard let thumbnails else { continue }
            Task { [weak self, thumbnails] in
                let image = await thumbnails.image(for: id, maxPixels: GalleryThumbnails.gridPixels)
                guard let self, let image, self.slots.indices.contains(place), self.slots[place].id == id,
                      self.slots[place].generation == generation else { return }
                self.slots[place].material.diffuse.contents = image
            }
        }
    }

    // MARK: Scene

    private func prepareBakedMaterials(in root: SCNNode) {
        root.enumerateHierarchy { node, _ in
            for material in node.geometry?.materials ?? [] {
                guard let name = material.name, name.hasPrefix("LM_") else { continue }
                BakedRoomKit.makeFlat(material)
                material.diffuse.wrapS = .clamp
                material.diffuse.wrapT = .clamp
                self.materialsByAtlas[String(name.dropFirst(3)), default: []].append(material)
            }
        }
    }

    // The sky pictures sit behind the window wall, and from the camera's side the window shows more sky to the left than the picture reaches (a black strip), so each picture is made bigger around its middle.
    private func prepareBackdrops() {
        for name in GalleryRoomManifest.backdrops {
            guard let backdrop = scene.rootNode.childNode(withName: name, recursively: true) else { continue }
            backdrop.enumerateHierarchy { node, _ in
                node.geometry?.materials.forEach(BakedRoomKit.makeFlat)
                node.castsShadow = false
            }
            guard let parent = backdrop.parent else { continue }
            let (low, high) = backdrop.boundingBox
            let middle = SCNVector3((low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2)
            let placed = backdrop.convertPosition(middle, to: parent)
            backdrop.pivot = SCNMatrix4MakeTranslation(middle.x, middle.y, middle.z)
            backdrop.position = placed
            backdrop.simdScale *= Self.backdropGrowth
        }
    }

    // The same pose in every room, seeing the whole width of the room whatever the shape of the iPad.
    private func buildCamera() {
        let camera = SCNCamera()
        camera.projectionDirection = .horizontal
        camera.fieldOfView = GalleryRoomLayout.horizontalFOV
        camera.zNear = 0.5
        camera.zFar = 60
        cameraNode.camera = camera
        cameraNode.simdPosition = SIMD3(GalleryRoomLayout.cameraX(room: 0), GalleryRoomLayout.cameraHeight,
                                        GalleryRoomLayout.cameraDistance)
        scene.rootNode.addChildNode(cameraNode)
    }
}
