//
//  CalibrationScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import UIKit
import simd

// The 3D layer over the camera picture in calibration: the two animals, the paint bucket with its liquid and the oil paint that streams into it, the same paint as on the canvas. One scene unit is one picture height.
final class CalibrationScene {
    let scene = SCNScene()
    let cameraNode: SCNNode

    // The stream of one animal: it leaves from `origin` and has been laid down as far as `painted` (0 at the animal to 1 at the liquid).
    private struct Stream {
        var origin: SIMD2<Float>
        var painted: Float
        // Lay the whole stream down again this frame (after the layer was cleared).
        var relay = false
    }

    // A stream that is being wiped off, from the animal's end to the bucket's end.
    private struct Ghost {
        var origin: SIMD2<Float>
        var extent: Float
        var front: Float = 0
        var seconds: Float
    }

    // How long a new stream takes to run from the animal into the bucket.
    private static let growSeconds: Float = 0.35
    // The animal can drift this far (in picture heights) before its stream moves with it.
    private static let followDistance: Float = 0.02
    private static let tidyEvery: Float = 0.5
    private static let streamRadius: Float = 0.0213
    // Each stamp is a short straight stroke between two points of the path. The paint layer takes at most 256 stamps a frame and silently drops the rest, so the strokes are long (about two radii) to keep two streams being laid again and the wiping well under that.
    private static let stampSpacing: Float = 0.04
    // The same 2048 texels across as the canvas, and a drop as wide, in picture heights, as a canvas stroke is in canvas heights, so the paint looks the same.
    private static let paintResolution = PaintLayer.defaultResolution
    private static let streamLift: Float = 0.12
    // A stream lays nearly its full coat in one pass, so a stream laid again after a wipe or a clear never shows thin or broken.
    private static let pourStyle: BrushStyle = {
        var style = BrushStyle.oil
        style.amount = 0.9
        return style
    }()
    // How long the paint takes to vanish from the animal to the bucket once the fist opens.
    private static let withdrawTime: Float = 0.8
    private static let animalScale: Float = 0.3
    // The animals sit in front of the bucket (0.2) and the paint (-0.1), so none of them hides an animal.
    private static let animalDepth: Float = 1.5
    // About as tall as the body figure in the opposite corner (a bit under a third of the picture, handle included).
    private static let bucketScale: Float = 0.195
    private static let bucketRimHeight: Float = 0.9 * bucketScale * 0.94
    // How far the bucket reaches from its base on a side and below it, in picture heights; the page uses these to keep it off the screen edge.
    static let bucketHalfWidth: Float = 0.63 * bucketScale
    static let bucketFootDrop: Float = 0.435 * 0.35 * bucketScale
    private static let liquidBase: Float = 0.03
    private static let liquidTop: Float = 0.85

    private let bucketNode = SCNNode()
    private let liquidNode = SCNNode()
    private let liquid = SCNCone(topRadius: 0.4, bottomRadius: 0.4, height: 0.01)
    private let liquidMaterial = Toybox.balloon(.zero, wobble: 0.004, speed: 4)
    private var animals: [Critter] = []
    private var streams: [Stream?] = []
    private var ghosts: [Ghost] = []
    private var paintLayer: PaintLayer?
    // The paint in the bucket: a small canvas of the same oil paint, which each pouring animal stirs its colour into.
    private var bucketPaint: PaintLayer?
    private var stirClock: Float = 0
    private var stirPoints: [SIMD2<Float>?] = []
    private var paintAspect: Float = 0
    private var stampCount: Float = 0
    private var hasStirred = false
    private var hasPaint = false
    private var needsTidy = false
    private var tidyClock: Float = 0

    init() {
        cameraNode = CalibrationStudio.prepare(scene)
        buildBucket()
    }

    // Moves everything one frame: `bucketBase` is in picture terms (0 to 1, y down), the animals and the fill come from the calibration flow.
    func update(dt: Float, aspect: Float, step: CalibrationStep, critters: [CalibrationCritter], fill: PaintBucketFill,
                bucketBase: SIMD2<Float>) {
        updatePaintLayer(step: step, aspect: aspect)
        syncAnimals(with: critters, aspect: aspect)
        placeBucket(step: step, fill: fill, base: bucketBase, aspect: aspect)
        let mouth = bucketBase - SIMD2(0, Self.bucketRimHeight)
        let surface = SIMD2(mouth.x, bucketBase.y - (Self.liquidBase + fill.level * Self.liquidTop) * Self.bucketScale * 0.94)
        var anyPouring = false
        followAnimals(critters, step: step, aspect: aspect)
        keepBucketPaint(while: step)
        stirClock += dt
        wipeGhosts(mouth: mouth, surface: surface, aspect: aspect, dt: dt)
        // Wiping leaves faint specks, so once the old streams are gone (or every half second while the animals keep moving) the layer is cleared and the streams that are left are laid down again.
        if needsTidy {
            tidyClock += dt
            if ghosts.isEmpty || tidyClock > Self.tidyEvery {
                paintLayer?.clear()
                ghosts.removeAll()
                for i in streams.indices { streams[i]?.relay = true }
                needsTidy = false
                tidyClock = 0
            }
        }
        for (i, animal) in animals.enumerated() {
            let spot = CalibrationSpace.scenePoint(critters[i].position, aspect: aspect)
            let pouring = step == .filling && critters[i].isPouring
            anyPouring = anyPouring || pouring
            animal.update(dt: dt, target: SIMD3(spot.x, spot.y, Self.animalDepth), visible: step.showsAnimals, painting: pouring, beatPulse: 0)
            flowPaint(from: i, critter: critters[i], pouring: pouring, mouth: mouth, surface: surface, aspect: aspect, dt: dt)
            stir(from: i, pouring: pouring, fill: fill)
        }
        bucketPaint?.update(dt: dt)
        if hasPaint && !anyPouring && ghosts.isEmpty {
            paintLayer?.clear()
            hasPaint = false
        }
        paintLayer?.update(dt: dt)
    }

    // MARK: Parts

    private func buildBucket() {
        if let bucket = CalibrationModels.shared.bucket() {
            bucket.enumerateHierarchy { node, _ in
                for material in node.geometry?.materials ?? [] where material.name?.contains("Glass") == true {
                    material.lightingModel = .constant
                    material.diffuse.contents = UIColor(white: 0.92, alpha: 0.5)
                    material.transparency = 1
                    material.transparencyMode = .aOne
                    material.writesToDepthBuffer = false
                }
            }
            bucketNode.addChildNode(bucket)
        }
        liquid.firstMaterial = liquidMaterial
        liquid.radialSegmentCount = 48
        liquidNode.geometry = liquid
        // Drawn after the milky glass so the paint inside keeps its own colour.
        liquidNode.renderingOrder = 10
        liquidNode.isHidden = true
        bucketNode.addChildNode(liquidNode)
        bucketNode.simdScale = SIMD3(repeating: Self.bucketScale)
        bucketNode.eulerAngles = SCNVector3(0.35, 0, 0)
        bucketNode.isHidden = true
        scene.rootNode.addChildNode(bucketNode)
    }

    private func placeBucket(step: CalibrationStep, fill: PaintBucketFill, base uv: SIMD2<Float>, aspect: Float) {
        bucketNode.isHidden = !step.showsBucket
        let base = CalibrationSpace.scenePoint(uv, aspect: aspect)
        bucketNode.simdPosition = SIMD3(base.x, base.y, 0.2)
        let height = fill.level * Self.liquidTop
        liquidNode.isHidden = fill.level <= 0.001
        guard !liquidNode.isHidden else { return }
        let rim = 0.40 + (0.57 - 0.40) * (height / 0.9)
        liquid.height = CGFloat(height)
        liquid.bottomRadius = 0.40
        liquid.topRadius = CGFloat(rim)
        liquidNode.simdPosition = SIMD3(0, Self.liquidBase + height / 2, 0)
        liquidMaterial.diffuse.contents = Paint.platform(fill.color)
        liquidMaterial.emission.contents = Paint.platform(fill.color)
        liquidMaterial.emission.intensity = 0.5
    }

    // MARK: Paint in the bucket

    private static let bucketPaintResolution = 512
    private static let stirRadius: Float = 0.12
    private static let stirTurnsPerSecond: Float = 0.45

    // The bucket's paint lives as long as the bucket shows (through the countdown too), apart from the streams' paint layer.
    private func keepBucketPaint(while step: CalibrationStep) {
        if !step.showsBucket {
            if bucketPaint != nil { releaseBucketPaint() }
        } else if bucketPaint == nil && step == .filling {
            prepareBucketPaint()
        }
    }

    // The bucket's paint is laid on a small square canvas of oil paint, and its lit surface covers the liquid (top and sides).
    private func prepareBucketPaint() {
        let layer = PaintLayer(center: .zero, size: SIMD2(1, 1), z: 0, pixelsAcross: Self.bucketPaintResolution)
        guard layer.isAvailable, let surface = layer.surfaceMaterial else { return }
        surface.shaderModifiers = [.geometry: Toybox.wobbleShader]
        Toybox.setWobble(surface, 0.004)
        surface.setValue(NSNumber(value: 4), forKey: "wobbleSpeed")
        liquid.materials = [surface, surface, surface]
        bucketPaint = layer
    }

    private func releaseBucketPaint() {
        bucketPaint = nil
        stirPoints = []
        hasStirred = false
        liquid.materials = [liquidMaterial]
    }

    // While an animal pours, the bucket's paint is stirred in a slow swirl with the colour of everything poured so far, mixed the
    // way paints mix (`PaintBucketFill.pigment`), so the bucket holds one blended colour with the same oil texture as the stream.
    private func stir(from index: Int, pouring: Bool, fill: PaintBucketFill) {
        guard let bucketPaint else { return }
        if stirPoints.count != streams.count { stirPoints = Array(repeating: nil, count: streams.count) }
        if fill.level <= 0.001 && hasStirred {
            bucketPaint.clear()
            hasStirred = false
        }
        guard pouring else {
            stirPoints[index] = nil
            return
        }
        let color = fill.pigment
        // The whole surface takes the newest mix every frame, keeping its texture, so the bucket is always one colour.
        bucketPaint.recolor(at: .zero, radius: 0.9, color: color)
        // The first paint in covers the whole surface, so no bare canvas ever shows.
        if !hasStirred {
            var coat = BrushStyle.oil
            coat.amount = 1
            coat.bristles = 0
            bucketPaint.stamp(from: .zero, to: .zero, radius: 0.9, color: color, speed: 0.3, seed: 1, style: coat)
            hasStirred = true
        }
        let turn = stirClock * Self.stirTurnsPerSecond * 2 * .pi + Float(index) * .pi
        // The swirl reaches from the middle out to the rim and back, so within a few turns every part takes the newest mix.
        let reach = 0.05 + 0.62 * (0.5 + 0.5 * sin(stirClock * 1.3 + Float(index) * 2.1))
        let point = SIMD2(cos(turn), sin(turn)) * reach
        let from = stirPoints[index] ?? point
        bucketPaint.stamp(from: from, to: point, radius: Self.stirRadius, color: color, speed: 0.5,
                          seed: stirClock * 3.1 + Float(index) * 7.7, style: .oil, drag: point - from)
        stirPoints[index] = point
    }

    // The paint layer is the canvas's own (same shader and oil paint), laid over the picture just behind the animals. It holds hundreds of megabytes of textures, so it only exists while the bucket is being filled.
    private func updatePaintLayer(step: CalibrationStep, aspect: Float) {
        let needed = step == .filling || step == .releasing || hasPaint
        guard needed else {
            if paintLayer != nil {
                paintLayer?.node.removeFromParentNode()
                paintLayer = nil
                hasPaint = false
            }
            paintAspect = 0
            return
        }
        guard abs(aspect - paintAspect) > 0.005 else { return }
        paintLayer?.node.removeFromParentNode()
        let layer = PaintLayer(center: .zero, size: SIMD2(aspect, 1), z: -0.1, pixelsAcross: Self.paintResolution)
        scene.rootNode.addChildNode(layer.node)
        paintLayer = layer.isAvailable ? layer : nil
        paintAspect = aspect
        hasPaint = false
    }

    // One animal for each critter the flow has; a new pair replaces the old one.
    private func syncAnimals(with critters: [CalibrationCritter], aspect: Float) {
        guard animals.map(\.kind) != critters.map(\.kind) else { return }
        animals.forEach { $0.root.removeFromParentNode() }
        animals = critters.map { critter in
            let spot = CalibrationSpace.scenePoint(critter.position, aspect: aspect)
            let animal = critter.kind.make(at: SIMD3(spot.x, spot.y, Self.animalDepth))
            animal.sizeScale = Self.animalScale
            scene.rootNode.addChildNode(animal.root)
            return animal
        }
        streams = Array(repeating: nil, count: critters.count)
        ghosts = []
        paintLayer?.clear()
        hasPaint = false
    }

    // When a pouring animal drifts away from where its stream starts, the layer is cleared and every stream is laid down again
    // whole, from where its animal is now, in this same frame: there is only ever one stream per animal, however much the hand moves.
    private func followAnimals(_ critters: [CalibrationCritter], step: CalibrationStep, aspect: Float) {
        guard let paintLayer else { return }
        var moved = false
        for i in streams.indices where i < critters.count && step == .filling && critters[i].isPouring {
            guard let stream = streams[i] else { continue }
            if simd_length((critters[i].position - stream.origin) * SIMD2(aspect, 1)) > Self.followDistance {
                streams[i] = Stream(origin: critters[i].position, painted: 1)
                moved = true
            }
        }
        guard moved else { return }
        paintLayer.clear()
        ghosts.removeAll()
        needsTidy = false
        tidyClock = 0
        for i in streams.indices { streams[i]?.relay = true }
    }

    // One stream of wet paint per pouring animal, from the animal over the bucket's mouth and onto the liquid. It grows out of the animal, stays put while the animal hardly moves, follows it when it drifts away (see `followAnimals`) and is wiped off slowly when the fist opens.
    private func flowPaint(from index: Int, critter: CalibrationCritter, pouring: Bool, mouth: SIMD2<Float>, surface: SIMD2<Float>,
                           aspect: Float, dt: Float) {
        guard pouring else {
            if let stream = streams[index] {
                ghosts.append(Ghost(origin: stream.origin, extent: stream.painted, seconds: Self.withdrawTime))
                streams[index] = nil
            }
            return
        }
        guard let paintLayer else { return }
        var stream = streams[index] ?? Stream(origin: critter.position, painted: 0)
        let before = stream.relay ? 0 : stream.painted
        stream.relay = false
        stream.painted = min(stream.painted + dt / Self.growSeconds, 1)
        let length = streamLength(origin: stream.origin, mouth: mouth, surface: surface, aspect: aspect)
        let steps = max(Int(((stream.painted - before) * length / Self.stampSpacing).rounded(.up)), 1)
        var previous = streamPoint(stream.origin, t: before, mouth: mouth, surface: surface, aspect: aspect)
        for k in 1...steps {
            let t = before + (stream.painted - before) * Float(k) / Float(steps)
            let spot = streamPoint(stream.origin, t: t, mouth: mouth, surface: surface, aspect: aspect)
            stampCount += 1
            paintLayer.stamp(from: previous, to: spot, radius: Self.streamRadius * (1 - 0.25 * t), color: Paint.pigment(critter.kind.colorIndex),
                             speed: 1, seed: Float(index) * 13.7 + stampCount * 2.3, style: Self.pourStyle)
            previous = spot
        }
        streams[index] = stream
        hasPaint = true
    }

    // Wiping spots walk along the old streams from the animal's end to the bucket's end, so the paint nearest the hand goes first.
    // A spot that would touch a stream still pouring is skipped, so wiping an old stream never cuts a gap into a live one
    // (near the bucket the old and new paths run close together); what it leaves is cleared at the next tidy.
    private func wipeGhosts(mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float, dt: Float) {
        guard let paintLayer else {
            ghosts.removeAll()
            return
        }
        let radius = Self.streamRadius * 1.8
        let live = streams.compactMap { $0 }.map { stream in
            livePath(stream, mouth: mouth, surface: surface, aspect: aspect)
        }
        let keepClear = radius + Self.streamRadius
        for g in ghosts.indices {
            let front = ghosts[g].front
            let next = min(front + dt / ghosts[g].seconds, 1)
            let length = streamLength(origin: ghosts[g].origin, mouth: mouth, surface: surface, aspect: aspect) * ghosts[g].extent
            let steps = max(Int(((next - front) * length / (radius * 0.8)).rounded(.up)), 1)
            for k in 0...steps {
                let t = (front + (next - front) * Float(k) / Float(steps)) * ghosts[g].extent
                let spot = streamPoint(ghosts[g].origin, t: t, mouth: mouth, surface: surface, aspect: aspect)
                guard live.allSatisfy({ PourPath.distance(from: spot, toPathThrough: $0) > keepClear }) else {
                    needsTidy = true
                    continue
                }
                paintLayer.erase(at: spot, radius: radius, dt: 0.1)
            }
            ghosts[g].front = next
        }
        ghosts.removeAll { $0.front >= 1 }
    }

    // Points along the part of a stream that is laid down, close enough together to measure distances against.
    private func livePath(_ stream: Stream, mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float) -> [SIMD2<Float>] {
        let length = streamLength(origin: stream.origin, mouth: mouth, surface: surface, aspect: aspect) * stream.painted
        let steps = max(Int((length / Self.stampSpacing).rounded(.up)), 1)
        return (0...steps).map { k in
            streamPoint(stream.origin, t: stream.painted * Float(k) / Float(steps), mouth: mouth, surface: surface, aspect: aspect)
        }
    }

    private func streamPoint(_ origin: SIMD2<Float>, t: Float, mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float) -> SIMD2<Float> {
        let uv = PourPath.point(from: origin, mouth: mouth, surface: surface, t: t, lift: Self.streamLift)
        return CalibrationSpace.scenePoint(uv, aspect: aspect)
    }

    private func streamLength(origin: SIMD2<Float>, mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float) -> Float {
        simd_length((mouth - origin) * SIMD2(aspect, 1)) * 1.2 + simd_length(surface - mouth)
    }
}
