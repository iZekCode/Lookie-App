//
//  CalibrationScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import UIKit
import simd

// The 3D layer over the camera picture in calibration: the two animals, the beret on the child's head, the paint bucket with its liquid and the paint that streams into it, grown with the same paint texture as the canvas. One scene unit is one picture height.
final class CalibrationScene {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    // The stream of one animal: it leaves from `origin` and has been laid down as far as `painted` (0 at the animal to 1 at the liquid).
    private struct Stream {
        var origin: SIMD2<Float>
        var painted: Float
        // While an older stream beside it is being wiped off, this one is laid down again every frame so the wiping does not eat it.
        var refresh: Float = 0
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
    private static let followDistance: Float = 0.05
    private static let followWipeSeconds: Float = 0.2
    private static let streamRadius: Float = 0.0213
    // The same 2048 texels across as the canvas, and a drop as wide, in picture heights, as a canvas stroke is in canvas heights, so the paint grows the same texture.
    private static let paintResolution = PaintLayer.defaultResolution
    private static let streamLift: Float = 0.12
    // How long the paint takes to vanish from the animal to the bucket once the fist opens.
    private static let withdrawTime: Float = 0.8
    private static let animalScale: Float = 0.3
    // The animals sit in front of the hat (0.5), the bucket (0.2) and the paint (-0.1), so none of them hides an animal.
    private static let animalDepth: Float = 1.5
    // About as tall as the body figure in the opposite corner (a bit under a third of the picture, handle included).
    private static let bucketScale: Float = 0.195
    private static let bucketRimHeight: Float = 0.9 * bucketScale * 0.94
    // How far the bucket reaches from its base on a side and below it, in picture heights; the page uses these to keep it off the screen edge.
    static let bucketHalfWidth: Float = 0.63 * bucketScale
    static let bucketFootDrop: Float = 0.435 * 0.35 * bucketScale
    private static let beretWidth: Float = 2.1
    // Sizes in shoulder widths: the beret is a little wider than the head and its band sits on the forehead; the invisible head is an ellipsoid a little under the band.
    private static let beretFit: Float = 0.75
    private static let hatAboveNose: Float = 0.26
    private static let headBelowHat: Float = 0.2
    private static let headRadii = SIMD3<Float>(0.32, 0.40, 0.30)
    // A negative tilt lifts the front edge of the beret, so its top faces a little upward.
    private static let beretTilt: Float = -0.12
    private static let liquidBase: Float = 0.03
    private static let liquidTop: Float = 0.85

    private let hatNode = SCNNode()
    private let headNode = SCNNode()
    private let bucketNode = SCNNode()
    private let liquidNode = SCNNode()
    private let liquid = SCNCone(topRadius: 0.4, bottomRadius: 0.4, height: 0.01)
    private let liquidMaterial = Toybox.balloon(.zero, wobble: 0.004, speed: 4)
    private var animals: [Critter] = []
    private var streams: [Stream?] = []
    private var ghosts: [Ghost] = []
    private var paintLayer: PaintLayer?
    private var paintAspect: Float = 0
    private var stampCount: Float = 0
    private var hasPaint = false
    private var hatSpot: SIMD2<Float>?

    init() {
        scene.background.contents = UIColor.clear
        scene.lightingEnvironment.contents = Studio.environment()
        scene.lightingEnvironment.intensity = 0.7

        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = 0.5
        camera.zNear = 0.1
        camera.zFar = 20
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.exposureOffset = -0.5
        cameraNode.camera = camera
        cameraNode.simdPosition = SIMD3(0, 0, 5)
        scene.rootNode.addChildNode(cameraNode)

        let key = SCNLight()
        key.type = .directional
        key.intensity = 500
        let keyNode = SCNNode()
        keyNode.light = key
        keyNode.simdPosition = SIMD3(0, 3, 6)
        keyNode.simdLook(at: .zero)
        scene.rootNode.addChildNode(keyNode)

        let fill = SCNLight()
        fill.type = .ambient
        fill.intensity = 220
        let fillNode = SCNNode()
        fillNode.light = fill
        scene.rootNode.addChildNode(fillNode)

        buildHat()
        buildBucket()
    }

    // Moves everything one frame: `head`, `shoulderWidth` and `bucketBase` are in picture terms (0 to 1, y down), the animals and the fill come from the calibration flow.
    func update(dt: Float, aspect: Float, step: CalibrationStep, critters: [CalibrationCritter], fill: PaintBucketFill,
                head: SIMD2<Float>?, shoulderWidth: Float, bucketBase: SIMD2<Float>) {
        updatePaintLayer(step: step, aspect: aspect)
        syncAnimals(with: critters, aspect: aspect)
        placeHat(step: step, head: head, shoulderWidth: shoulderWidth, aspect: aspect, dt: dt)
        placeBucket(step: step, fill: fill, base: bucketBase, aspect: aspect)
        let mouth = bucketBase - SIMD2(0, Self.bucketRimHeight)
        let surface = SIMD2(mouth.x, bucketBase.y - (Self.liquidBase + fill.level * Self.liquidTop) * Self.bucketScale * 0.94)
        var anyPouring = false
        wipeGhosts(mouth: mouth, surface: surface, aspect: aspect, dt: dt)
        for (i, animal) in animals.enumerated() {
            let spot = CalibrationSpace.scenePoint(critters[i].position, aspect: aspect)
            let pouring = step == .filling && critters[i].isPouring
            anyPouring = anyPouring || pouring
            animal.update(dt: dt, target: SIMD3(spot.x, spot.y, Self.animalDepth), visible: step.showsAnimals, painting: pouring, beatPulse: 0)
            flowPaint(from: i, critter: critters[i], pouring: pouring, mouth: mouth, surface: surface, aspect: aspect, dt: dt)
        }
        if hasPaint && !anyPouring && ghosts.isEmpty {
            paintLayer?.clear()
            hasPaint = false
        }
        paintLayer?.update(dt: dt)
    }

    // MARK: Parts

    private func buildHat() {
        if let beret = CalibrationModels.shared.beret() { hatNode.addChildNode(beret) }
        hatNode.isHidden = true
        scene.rootNode.addChildNode(hatNode)

        // An invisible head: it writes depth but no colour, so the back of the beret (and its inner curve) disappears behind it, as if the hat sat on a head.
        let head = SCNSphere(radius: 1)
        let hidden = SCNMaterial()
        hidden.lightingModel = .constant
        hidden.colorBufferWriteMask = []
        hidden.writesToDepthBuffer = true
        head.materials = [hidden]
        headNode.name = "headOccluder"
        headNode.geometry = head
        headNode.renderingOrder = -10
        headNode.isHidden = true
        scene.rootNode.addChildNode(headNode)
    }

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

    private func placeHat(step: CalibrationStep, head: SIMD2<Float>?, shoulderWidth: Float, aspect: Float, dt: Float) {
        guard step.showsHat, let head else {
            hatNode.isHidden = true
            headNode.isHidden = true
            hatSpot = nil
            return
        }
        let width = shoulderWidth * aspect
        let target = CalibrationSpace.scenePoint(head, aspect: aspect) + SIMD2(0, Self.hatAboveNose * width)
        let spot = hatSpot ?? target
        let next = spot + (target - spot) * min(1, dt * 12)
        hatSpot = next
        hatNode.simdPosition = SIMD3(next.x, next.y, 0.5)
        hatNode.simdScale = SIMD3(repeating: Self.beretFit * width / Self.beretWidth)
        hatNode.eulerAngles = SCNVector3(Self.beretTilt, 0, 0)
        hatNode.isHidden = false
        headNode.simdPosition = SIMD3(next.x, next.y - Self.headBelowHat * width, 0.5)
        headNode.simdScale = SIMD3(Self.headRadii.x, Self.headRadii.y, Self.headRadii.z) * width
        headNode.isHidden = false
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

    // The paint layer is the canvas's own (same shader and grown paint texture), laid over the picture just behind the animals. It holds hundreds of megabytes of textures, so it only exists while the bucket is being filled.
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

    // One stream of wet paint per pouring animal, from the animal over the bucket's mouth and onto the liquid. It grows out of the animal, stays put while the animal hardly moves, moves with it when it drifts away (the old stream is wiped off quickly) and is wiped off slowly when the fist opens.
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
        var instant = false
        let drift = simd_length((critter.position - stream.origin) * SIMD2(aspect, 1))
        if streams[index] != nil && drift > Self.followDistance {
            ghosts.append(Ghost(origin: stream.origin, extent: stream.painted, seconds: Self.followWipeSeconds))
            if ghosts.count > 8 { ghosts.removeFirst() }
            stream = Stream(origin: critter.position, painted: 0, refresh: Self.followWipeSeconds + 0.1)
            instant = true
        }
        let before = stream.refresh > 0 ? 0 : stream.painted
        stream.refresh = max(stream.refresh - dt, 0)
        stream.painted = instant ? 1 : min(stream.painted + dt / Self.growSeconds, 1)
        let length = streamLength(origin: stream.origin, mouth: mouth, surface: surface, aspect: aspect)
        let steps = max(Int(((stream.painted - before) * length / (Self.streamRadius * 0.5)).rounded(.up)), 1)
        var previous = streamPoint(stream.origin, t: before, mouth: mouth, surface: surface, aspect: aspect)
        for k in 1...steps {
            let t = before + (stream.painted - before) * Float(k) / Float(steps)
            let spot = streamPoint(stream.origin, t: t, mouth: mouth, surface: surface, aspect: aspect)
            stampCount += 1
            paintLayer.stamp(from: previous, to: spot, radius: Self.streamRadius * (1 - 0.25 * t), color: critter.kind.signatureColor,
                             speed: 1, seed: Float(index) * 13.7 + stampCount * 2.3, style: .wash,
                             strokeSeed: Float(index) * 13.7, ncaModel: critter.kind.colorIndex)
            previous = spot
        }
        streams[index] = stream
        hasPaint = true
    }

    // Wiping spots walk along the old streams from the animal's end to the bucket's end, so the paint nearest the hand goes first.
    private func wipeGhosts(mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float, dt: Float) {
        guard let paintLayer else {
            ghosts.removeAll()
            return
        }
        let radius = Self.streamRadius * 1.8
        for g in ghosts.indices {
            let front = ghosts[g].front
            let next = min(front + dt / ghosts[g].seconds, 1)
            let length = streamLength(origin: ghosts[g].origin, mouth: mouth, surface: surface, aspect: aspect) * ghosts[g].extent
            let steps = max(Int(((next - front) * length / (radius * 0.8)).rounded(.up)), 1)
            for k in 0...steps {
                let t = (front + (next - front) * Float(k) / Float(steps)) * ghosts[g].extent
                paintLayer.erase(at: streamPoint(ghosts[g].origin, t: t, mouth: mouth, surface: surface, aspect: aspect), radius: radius, dt: 0.1)
            }
            ghosts[g].front = next
        }
        ghosts.removeAll { $0.front >= 1 }
    }

    private func streamPoint(_ origin: SIMD2<Float>, t: Float, mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float) -> SIMD2<Float> {
        let uv = PourPath.point(from: origin, mouth: mouth, surface: surface, t: t, lift: Self.streamLift)
        return CalibrationSpace.scenePoint(uv, aspect: aspect)
    }

    private func streamLength(origin: SIMD2<Float>, mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float) -> Float {
        simd_length((mouth - origin) * SIMD2(aspect, 1)) * 1.2 + simd_length(surface - mouth)
    }
}
