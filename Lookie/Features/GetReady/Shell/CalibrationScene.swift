//
//  CalibrationScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import RealityKit
import simd

// The 3D layer over the camera picture in calibration: the two animals, two paint buckets (one for each hand) with their liquid, and the oil paint that streams into them, the same paint as on the canvas. One scene unit is one picture height.
@MainActor
final class CalibrationScene {
    let root = Entity()
    private let studio: CalibrationStudio

    // The stream of one animal: it leaves from `origin` and has been laid down as far as `painted` (0 at the animal to 1 at the liquid).
    private struct Stream {
        var origin: SIMD2<Float>
        var painted: Float
        var bucket: Int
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

    private static let growSeconds: Float = 0.35
    private static let followDistance: Float = 0.02
    private static let tidyEvery: Float = 0.5
    private static let streamRadius: Float = 0.0213
    private static let stampSpacing: Float = 0.04
    private static let paintResolution = PaintSimulation.defaultResolution
    private static let streamLift: Float = 0.12
    private static let pourStyle: BrushStyle = {
        var style = BrushStyle.oil
        style.amount = 0.9
        return style
    }()
    private static let withdrawTime: Float = 0.8
    private static let animalScale: Float = 0.3
    private static let animalDepth: Float = 1.5
    private let buckets = (0..<CalibrationFlow.bucketCount).map { _ in CalibrationBucket() }
    private var animals: [RealityCritter] = []
    private var unlitAnimals: [RealityCritter] = []
    private var streams: [Stream?] = []
    private var ghosts: [Ghost] = []
    private var paintLayer: RealityPaintLayer?
    private var paintAspect: Float = 0
    private var stampCount: Float = 0
    private var hasPaint = false
    private var needsTidy = false
    private var tidyClock: Float = 0

    init() {
        studio = CalibrationStudio(in: root)
        buckets.forEach { root.addChild($0.entity) }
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
        lightNewParts()
        if hasPaint && !anyPouring && ghosts.isEmpty {
            paintLayer?.clear()
            hasPaint = false
        }
        paintLayer?.update(dt: dt)
    }

    // MARK: Parts

    // Models that came in since the last frame (an animal or a bucket whose file was read late) take the studio's soft light.
    private func lightNewParts() {
        for bucket in buckets where bucket.needsLight {
            studio.light(bucket.entity)
            bucket.needsLight = false
        }
        unlitAnimals.removeAll { animal in
            guard animal.isHung else { return false }
            studio.light(animal.root)
            return true
        }
    }

    // The paint layer is the canvas's own (same shader and oil paint), laid over the picture just behind the animals. It holds hundreds of megabytes of textures, so it only exists while the bucket is being filled.
    private func updatePaintLayer(step: CalibrationStep, aspect: Float) {
        let needed = step == .filling || step == .releasing || hasPaint
        guard needed else {
            if paintLayer != nil {
                paintLayer?.entity.removeFromParent()
                paintLayer = nil
                hasPaint = false
            }
            paintAspect = 0
            return
        }
        guard abs(aspect - paintAspect) > 0.005 else { return }
        paintLayer?.entity.removeFromParent()
        let layer = RealityPaintLayer(center: .zero, size: SIMD2(aspect, 1), z: -0.1, pixelsAcross: Self.paintResolution)
        root.addChild(layer.entity)
        studio.light(layer.entity)
        paintLayer = layer.isAvailable ? layer : nil
        paintAspect = aspect
        hasPaint = false
    }

    // One animal for each critter the flow has; a new pair replaces the old one.
    private func syncAnimals(with critters: [CalibrationCritter], aspect: Float) {
        guard animals.map(\.kind) != critters.map(\.kind) else { return }
        animals.forEach { $0.root.removeFromParent() }
        animals = critters.map { critter in
            let spot = CalibrationSpace.scenePoint(critter.position, aspect: aspect)
            let animal = RealityCritter(kind: critter.kind, color: critter.kind.signatureColor, at: SIMD3(spot.x, spot.y, Self.animalDepth))
            animal.sizeScale = Self.animalScale
            root.addChild(animal.root)
            return animal
        }
        unlitAnimals = animals
        streams = Array(repeating: nil, count: critters.count)
        ghosts = []
        paintLayer?.clear()
        hasPaint = false
    }

    // When a pouring animal drifts away, its stream is laid down again whole, so there is one stream per animal.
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
        guard let paintLayer, let pigment = critter.kind.pigment else { return }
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
            paintLayer.stamp(from: previous, to: spot, radius: Self.streamRadius * (1 - 0.25 * t), color: pigment,
                             speed: 1, seed: Float(index) * 13.7 + stampCount * 2.3, style: Self.pourStyle)
            previous = spot
        }
        streams[index] = stream
        hasPaint = true
    }

    // Wipes old streams from the animal's end to the bucket's end, skipping spots that would cut a live stream.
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
