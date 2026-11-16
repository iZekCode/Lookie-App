//
//  CalibrationModels.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import os

// The designer's beret and paint bucket, read once; every call gives a fresh copy that stands upright with its origin at the bottom middle.
final class CalibrationModels {
    static let shared = CalibrationModels()

    private var beretNode: SCNNode?
    private var bucketNode: SCNNode?
    private var loaded = false
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "CalibrationModels")

    // Reads both files now, so the calibration page does not stall when they first show.
    func preload() {
        guard !loaded else { return }
        loaded = true
        beretNode = Self.part(named: "HatGroup", in: "beret_and_net")
        bucketNode = Self.part(named: "PaintBucket", in: "paint_bucket")
    }

    // A fresh beret, or nil when the file or the part is missing.
    func beret() -> SCNNode? {
        preload()
        return beretNode?.clone()
    }

    // A fresh bucket, or nil when the file or the part is missing.
    func bucket() -> SCNNode? {
        preload()
        return bucketNode?.clone()
    }

    private static func part(named name: String, in file: String) -> SCNNode? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "usdz", subdirectory: "calibration")
                ?? Bundle.main.url(forResource: file, withExtension: "usdz"),
              let scene = try? SCNScene(url: url, options: nil) else {
            log.error("\(file).usdz could not be read")
            return nil
        }
        guard let found = scene.rootNode.childNode(withName: name, recursively: true) else {
            log.error("\(name) is not in \(file).usdz")
            return nil
        }
        let part = found.clone()
        part.removeFromParentNode()
        part.enumerateHierarchy { node, _ in
            for key in node.animationKeys { node.removeAnimation(forKey: key) }
            node.skinner = nil
            // SceneKit smooths the dome and band into a huge blocky shape, so the smoothing stays off.
            node.geometry?.subdivisionLevel = 0
        }
        // The files are Z-up (Blender); SceneKit stands on Y, so tip the part upright and put its origin at the bottom middle.
        part.position = SCNVector3Zero
        part.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        let upright = SCNNode()
        upright.addChildNode(part)
        let (low, high) = upright.boundingBox
        part.position = SCNVector3(-(low.x + high.x) / 2, -low.y, -(low.z + high.z) / 2)
        let holder = SCNNode()
        holder.name = name
        holder.addChildNode(upright)
        return holder
    }
}
