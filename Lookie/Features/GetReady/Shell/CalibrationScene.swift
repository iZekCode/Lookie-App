//
//  CalibrationScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import UIKit
import simd

// The 3D layer over the camera picture in calibration: the two animals, the beret on the child's head, the paint bucket with its liquid and the blobs of paint that fly into it. One scene unit is one picture height.
final class CalibrationScene {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    private struct Blob {
        let node: SCNNode
        var age: Float = .infinity
        var from = SIMD2<Float>.zero
    }

    private static let blobLife: Float = 0.6
    private static let blobsPerAnimal = 24
    private static let blobsPerSecond: Float = 20
    private static let animalScale: Float = 0.3
    private static let bucketScale: Float = 0.27
    private static let beretWidth: Float = 2.1
    // A negative tilt lifts the front edge of the beret, so its top faces a little upward.
    private static let beretTilt: Float = -0.12
    private static let liquidBase: Float = 0.03
    private static let liquidTop: Float = 0.85

    private let hatNode = SCNNode()
    private let bucketNode = SCNNode()
    private let liquidNode = SCNNode()
    private let liquid = SCNCone(topRadius: 0.4, bottomRadius: 0.4, height: 0.01)
    private let liquidMaterial = Toybox.balloon(.zero, wobble: 0.004, speed: 4)
    private var animals: [Critter] = []
    private var blobs: [[Blob]] = []
    private var spawnClock: [Float] = []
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

    // Moves everything one frame: `head` and `shoulderWidth` are in picture terms (0 to 1), the animals and the fill come from the calibration flow.
    func update(dt: Float, aspect: Float, step: CalibrationStep, critters: [CalibrationCritter],
                fill: PaintBucketFill, head: SIMD2<Float>?, shoulderWidth: Float) {
        syncAnimals(with: critters, aspect: aspect)
        placeHat(step: step, head: head, shoulderWidth: shoulderWidth, aspect: aspect, dt: dt)
        placeBucket(step: step, fill: fill, aspect: aspect)
        for (i, animal) in animals.enumerated() {
            let spot = CalibrationSpace.scenePoint(critters[i].position, aspect: aspect)
            let pouring = step == .filling && critters[i].isPouring
            animal.update(dt: dt, target: SIMD3(spot.x, spot.y, 0), visible: step.showsAnimals, painting: pouring, beatPulse: 0)
            flowPaint(from: i, critter: critters[i], pouring: pouring, aspect: aspect, dt: dt)
        }
    }

    // MARK: Parts

    private func buildHat() {
        if let beret = CalibrationModels.shared.beret() { hatNode.addChildNode(beret) }
        hatNode.isHidden = true
        scene.rootNode.addChildNode(hatNode)
    }

    private func buildBucket() {
        if let bucket = CalibrationModels.shared.bucket() {
            bucket.enumerateHierarchy { node, _ in
                for material in node.geometry?.materials ?? [] where material.name?.contains("Glass") == true {
                    material.lightingModel = .constant
                    material.diffuse.contents = UIColor(white: 1, alpha: 0.16)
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
            hatSpot = nil
            return
        }
        let width = shoulderWidth * aspect
        let target = CalibrationSpace.scenePoint(head, aspect: aspect) + SIMD2(0, 0.28 * width)
        let spot = hatSpot ?? target
        let next = spot + (target - spot) * min(1, dt * 12)
        hatSpot = next
        hatNode.simdPosition = SIMD3(next.x, next.y, 0.5)
        hatNode.simdScale = SIMD3(repeating: 0.9 * width / Self.beretWidth)
        hatNode.eulerAngles = SCNVector3(Self.beretTilt, 0, 0)
        hatNode.isHidden = false
    }

    private func placeBucket(step: CalibrationStep, fill: PaintBucketFill, aspect: Float) {
        bucketNode.isHidden = !step.showsBucket
        let base = CalibrationSpace.scenePoint(CalibrationLayout.bucketBase, aspect: aspect)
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

    // One animal for each critter the flow has; a new pair replaces the old one.
    private func syncAnimals(with critters: [CalibrationCritter], aspect: Float) {
        guard animals.map(\.kind) != critters.map(\.kind) else { return }
        animals.forEach { $0.root.removeFromParentNode() }
        blobs.flatMap { $0 }.forEach { $0.node.removeFromParentNode() }
        animals = critters.map { critter in
            let spot = CalibrationSpace.scenePoint(critter.position, aspect: aspect)
            let animal = critter.kind.make(at: SIMD3(spot.x, spot.y, 0))
            animal.sizeScale = Self.animalScale
            scene.rootNode.addChildNode(animal.root)
            return animal
        }
        blobs = critters.map { critter in
            let material = Toybox.balloon(critter.kind.signatureColor, wobble: 0, speed: 1)
            return (0..<Self.blobsPerAnimal).map { _ in
                let node = SCNNode(geometry: SCNSphere(radius: 0.012))
                node.geometry?.firstMaterial = material
                node.isHidden = true
                scene.rootNode.addChildNode(node)
                return Blob(node: node)
            }
        }
        spawnClock = Array(repeating: 0, count: critters.count)
    }

    // Blobs of the animal's colour leave it at a steady rate while it pours and arc into the bucket.
    private func flowPaint(from index: Int, critter: CalibrationCritter, pouring: Bool, aspect: Float, dt: Float) {
        if pouring {
            spawnClock[index] += dt
            while spawnClock[index] >= 1 / Self.blobsPerSecond {
                spawnClock[index] -= 1 / Self.blobsPerSecond
                if let free = blobs[index].firstIndex(where: { $0.age >= Self.blobLife }) {
                    blobs[index][free].age = 0
                    blobs[index][free].from = critter.position
                }
            }
        } else {
            spawnClock[index] = 0
        }
        for j in blobs[index].indices {
            blobs[index][j].age += dt
            let t = blobs[index][j].age / Self.blobLife
            let node = blobs[index][j].node
            guard t < 1 else {
                node.isHidden = true
                continue
            }
            let uv = PourArc.point(from: blobs[index][j].from, to: CalibrationLayout.bucketMouth, t: t, lift: 0.12)
            let spot = CalibrationSpace.scenePoint(uv, aspect: aspect)
            node.simdPosition = SIMD3(spot.x, spot.y, 0.3)
            node.simdScale = SIMD3(repeating: 1 - 0.4 * t)
            node.isHidden = false
        }
    }
}
