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

    // One drop of paint on its way from an animal to the bucket; its path is stamped as wet paint.
    private struct Drop {
        var age: Float = .infinity
        var from = SIMD2<Float>.zero
        var last: SIMD2<Float>?
    }

    private static let dropLife: Float = 0.6
    private static let dropsPerAnimal = 24
    private static let dropsPerSecond: Float = 20
    private static let dropRadius: Float = 0.0213
    // The same 2048 texels across as the canvas, and a drop as wide, in picture heights, as a canvas stroke is in canvas heights, so the paint grows the same texture.
    private static let paintResolution = PaintLayer.defaultResolution
    private static let dropLift: Float = 0.12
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
    private var drops: [[Drop]] = []
    private var spawnClock: [Float] = []
    private var paintLayer: PaintLayer?
    private var paintAspect: Float = 0
    private var dropCount: Float = 0
    private var hasPaint = false
    private var wasPouring: [Bool] = []
    private var origins: [SIMD2<Float>?] = []
    private var withdrawn: [Float?] = []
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
        for (i, animal) in animals.enumerated() {
            let spot = CalibrationSpace.scenePoint(critters[i].position, aspect: aspect)
            let pouring = step == .filling && critters[i].isPouring
            anyPouring = anyPouring || pouring
            animal.update(dt: dt, target: SIMD3(spot.x, spot.y, Self.animalDepth), visible: step.showsAnimals, painting: pouring, beatPulse: 0)
            flowPaint(from: i, critter: critters[i], pouring: pouring, mouth: mouth, surface: surface, aspect: aspect, dt: dt)
        }
        if hasPaint && !anyPouring && withdrawn.allSatisfy({ $0 == nil }) {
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
        drops = critters.map { _ in Array(repeating: Drop(), count: Self.dropsPerAnimal) }
        spawnClock = Array(repeating: 0, count: critters.count)
        wasPouring = Array(repeating: false, count: critters.count)
        origins = Array(repeating: nil, count: critters.count)
        withdrawn = Array(repeating: nil, count: critters.count)
        paintLayer?.clear()
        hasPaint = false
    }

    // Drops of the animal's paint leave it at a steady rate while it pours, arc over the bucket and fall onto the liquid; each one lays wet paint along its path. When the fist opens the paint stops at the animal and vanishes from there towards the bucket.
    private func flowPaint(from index: Int, critter: CalibrationCritter, pouring: Bool, mouth: SIMD2<Float>, surface: SIMD2<Float>,
                           aspect: Float, dt: Float) {
        if pouring {
            wasPouring[index] = true
            withdrawn[index] = nil
            origins[index] = critter.position
            spawnClock[index] += dt
            while spawnClock[index] >= 1 / Self.dropsPerSecond {
                spawnClock[index] -= 1 / Self.dropsPerSecond
                if let free = drops[index].firstIndex(where: { $0.age >= Self.dropLife }) {
                    drops[index][free].age = 0
                    drops[index][free].from = critter.position
                    drops[index][free].last = nil
                }
            }
        } else {
            spawnClock[index] = 0
            if wasPouring[index] {
                wasPouring[index] = false
                for j in drops[index].indices {
                    drops[index][j].age = .infinity
                    drops[index][j].last = nil
                }
                if hasPaint { withdrawn[index] = 0 }
            }
        }
        guard let paintLayer else { return }
        for j in drops[index].indices {
            drops[index][j].age += dt
            let t = drops[index][j].age / Self.dropLife
            guard t < 1 else { continue }
            let uv = PourPath.point(from: drops[index][j].from, mouth: mouth, surface: surface, t: t, lift: Self.dropLift)
            let spot = CalibrationSpace.scenePoint(uv, aspect: aspect)
            let before = drops[index][j].last.map { CalibrationSpace.scenePoint($0, aspect: aspect) } ?? spot
            dropCount += 1
            paintLayer.stamp(from: before, to: spot, radius: Self.dropRadius * (1 - 0.3 * t), color: critter.kind.signatureColor,
                             speed: 1, seed: Float(index) * 13.7 + dropCount * 2.3, style: .wash,
                             strokeSeed: Float(index) * 13.7, ncaModel: critter.kind.colorIndex)
            drops[index][j].last = uv
            hasPaint = true
        }
        withdrawPaint(index: index, mouth: mouth, surface: surface, aspect: aspect, dt: dt)
    }

    // A wiping spot walks along the stream from the animal to the bucket, so the paint nearest the hand goes first.
    private func withdrawPaint(index: Int, mouth: SIMD2<Float>, surface: SIMD2<Float>, aspect: Float, dt: Float) {
        guard let paintLayer, let front = withdrawn[index], let origin = origins[index] else { return }
        let next = min(front + dt / Self.withdrawTime, 1)
        let radius = Self.dropRadius * 1.8
        let length = simd_length(mouth - origin) + simd_length(surface - mouth)
        let steps = max(Int(((next - front) * length / (radius * 0.8)).rounded(.up)), 1)
        for k in 0...steps {
            let t = front + (next - front) * Float(k) / Float(steps)
            let uv = PourPath.point(from: origin, mouth: mouth, surface: surface, t: t, lift: Self.dropLift)
            paintLayer.erase(at: CalibrationSpace.scenePoint(uv, aspect: aspect), radius: radius, dt: 0.1)
        }
        withdrawn[index] = next >= 1 ? nil : next
    }
}
