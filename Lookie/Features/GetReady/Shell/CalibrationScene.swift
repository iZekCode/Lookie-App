//
//  CalibrationScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import simd

// The 3D layer over the camera picture in calibration: the two animals, two paint buckets (one for each hand) with their liquid, and the oil paint that streams into them, the same paint as on the canvas. One scene unit is one picture height.
final class CalibrationScene {
    let scene = SCNScene()
    let cameraNode: SCNNode

    // The stream of one animal: it leaves from `origin` and has been laid down as far as `painted` (0 at the animal to 1 at the liquid).
    private struct Stream {
        var origin: SIMD2<Float>
        var painted: Float
        var bucket: Int
        // Lay the whole stream down again this frame (after the layer was cleared).
        var relay = false
    }

    // A stream that is being wiped off, from the animal's end to the bucket's end.
    private struct Ghost {
        var origin: SIMD2<Float>
        var extent: Float
        var bucket: Int
        var front: Float = 0
        var seconds: Float
    }

    // Where the paint comes into a bucket and where it lands, in picture terms (0 to 1, y down).
    private struct Target {
        var mouth: SIMD2<Float>
        var surface: SIMD2<Float>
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
    private let buckets = (0..<CalibrationFlow.bucketCount).map { _ in CalibrationBucket() }
    private var animals: [Critter] = []
    private var streams: [Stream?] = []
    private var ghosts: [Ghost] = []
    private var paintLayer: PaintLayer?
    private var paintAspect: Float = 0
    private var stampCount: Float = 0
    private var hasPaint = false
    private var needsTidy = false
    private var tidyClock: Float = 0

    init() {
        cameraNode = CalibrationStudio.prepare(scene)
        buckets.forEach { scene.rootNode.addChildNode($0.node) }
    }

    // Moves everything one frame: `bucketBases` are in picture terms (0 to 1, y down), the animals and the fills come from the calibration flow.
    func update(dt: Float, aspect: Float, step: CalibrationStep, critters: [CalibrationCritter], fills: [PaintBucketFill],
                bucketBases: [SIMD2<Float>]) {
        guard fills.count == buckets.count, bucketBases.count == buckets.count else { return }
        updatePaintLayer(step: step, aspect: aspect)
        syncAnimals(with: critters, aspect: aspect)
        var targets: [Target] = []
        for (b, bucket) in buckets.enumerated() {
            bucket.place(step: step, fill: fills[b], base: bucketBases[b], aspect: aspect)
            bucket.keepPaint(while: step)
            targets.append(Target(mouth: CalibrationBucket.mouth(base: bucketBases[b]),
                                  surface: CalibrationBucket.surface(base: bucketBases[b], level: fills[b].level)))
        }
        var anyPouring = false
        followAnimals(critters, step: step, aspect: aspect)
        wipeGhosts(targets: targets, aspect: aspect, dt: dt)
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
            let side = critters[i].bucket ?? 0
            animal.update(dt: dt, target: SIMD3(spot.x, spot.y, Self.animalDepth), visible: step.showsAnimals, painting: pouring, beatPulse: 0)
            flowPaint(from: i, critter: critters[i], pouring: pouring, bucket: side, target: targets[side], aspect: aspect, dt: dt)
            for (b, bucket) in buckets.enumerated() {
                bucket.stir(animal: i, count: animals.count, pouring: pouring && side == b, fill: fills[b])
            }
        }
        buckets.forEach { $0.update(dt: dt) }
        if hasPaint && !anyPouring && ghosts.isEmpty {
            paintLayer?.clear()
            hasPaint = false
        }
        paintLayer?.update(dt: dt)
    }

    // MARK: Parts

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
                streams[i] = Stream(origin: critters[i].position, painted: 1, bucket: stream.bucket)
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
    private func flowPaint(from index: Int, critter: CalibrationCritter, pouring: Bool, bucket: Int, target: Target,
                           aspect: Float, dt: Float) {
        let mouth = target.mouth
        let surface = target.surface
        guard pouring else {
            if let stream = streams[index] {
                ghosts.append(Ghost(origin: stream.origin, extent: stream.painted, bucket: stream.bucket, seconds: Self.withdrawTime))
                streams[index] = nil
            }
            return
        }
        guard let paintLayer else { return }
        var stream = streams[index] ?? Stream(origin: critter.position, painted: 0, bucket: bucket)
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
    private func wipeGhosts(targets: [Target], aspect: Float, dt: Float) {
        guard let paintLayer else {
            ghosts.removeAll()
            return
        }
        let radius = Self.streamRadius * 1.8
        let live = streams.compactMap { $0 }.map { stream in
            livePath(stream, target: targets[stream.bucket], aspect: aspect)
        }
        let keepClear = radius + Self.streamRadius
        for g in ghosts.indices {
            let mouth = targets[ghosts[g].bucket].mouth
            let surface = targets[ghosts[g].bucket].surface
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
    private func livePath(_ stream: Stream, target: Target, aspect: Float) -> [SIMD2<Float>] {
        let mouth = target.mouth
        let surface = target.surface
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
