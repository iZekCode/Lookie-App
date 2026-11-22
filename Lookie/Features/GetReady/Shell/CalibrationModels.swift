//
//  CalibrationModels.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import os
import RealityKit

// The designer's beret and paint bucket, read once; every call gives a fresh copy that stands upright with its origin at the bottom middle, or nil while the files are not read yet.
@MainActor
final class CalibrationModels {
    static let shared = CalibrationModels()

    private var beretEntity: Entity?
    private var bucketEntity: Entity?
    private var loading: Task<Void, Never>?
    private static let log = Logger(subsystem: "LittleCrew.Lookie", category: "CalibrationModels")

    func preload() async {
        if let loading { return await loading.value }
        let task = Task { @MainActor in
            beretEntity = await Self.part(named: "HatGroup", in: "beret_and_net")
            bucketEntity = await Self.part(named: "PaintBucket", in: "paint_bucket")
        }
        loading = task
        await task.value
    }

    func beret() -> Entity? { beretEntity?.clone(recursive: true) }

    func bucket() -> Entity? { bucketEntity?.clone(recursive: true) }

    private static func part(named name: String, in file: String) async -> Entity? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "usdz", subdirectory: "calibration")
                ?? Bundle.main.url(forResource: file, withExtension: "usdz"),
              let scene = await RealityRoomKit.load(url, log: log) else {
            log.error("\(file).usdz could not be read")
            return nil
        }
        guard let found = scene.findEntity(named: name) else {
            log.error("\(name) is not in \(file).usdz")
            return nil
        }
        let part = found.clone(recursive: true)
        part.transform = Transform(rotation: simd_quatf(angle: -.pi / 2, axis: SIMD3(1, 0, 0)))
        let upright = Entity()
        upright.addChild(part)
        let bounds = upright.visualBounds(relativeTo: upright)
        part.position = SIMD3(-(bounds.min.x + bounds.max.x) / 2, -bounds.min.y, -(bounds.min.z + bounds.max.z) / 2)
        let holder = Entity()
        holder.name = name
        holder.addChild(upright)
        return holder
    }
}
