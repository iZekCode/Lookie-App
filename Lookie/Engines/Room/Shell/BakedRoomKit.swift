//
//  BakedRoomKit.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import SceneKit
import UIKit

// The small jobs every baked room needs, shared by the home room and the gallery rooms: load the file, show baked pictures without light, loop the animals and find the pictures in the bundle.
enum BakedRoomKit {
    // Reads a room file away from the main thread, which takes a moment; nil when it cannot be read.
    static func loadScene(_ url: URL, log: Logger) async -> SCNScene? {
        let started = Date()
        let scene = await Task.detached(priority: .userInitiated) { () -> SCNScene? in
            do {
                return try SCNScene(url: url, options: nil)
            } catch {
                log.error("\(url.lastPathComponent) did not load: \(error)")
                return nil
            }
        }.value
        if scene != nil { log.info("\(url.lastPathComponent) loaded in \(Date().timeIntervalSince(started)) s") }
        return scene
    }

    // A baked picture is the whole light, so the material ignores every SceneKit light and shows the picture as it is.
    static func makeFlat(_ material: SCNMaterial) {
        material.lightingModel = .constant
        material.diffuse.mipFilter = .linear
        material.diffuse.minificationFilter = .linear
        material.diffuse.magnificationFilter = .linear
    }

    // A camera imported from a room file draws with a wrong lens (the room looks torn into a fan), so copy its view angle and depth range into a new camera.
    static func freshCamera(like imported: SCNCamera) -> SCNCamera {
        let camera = SCNCamera()
        camera.projectionDirection = .vertical
        camera.fieldOfView = imported.fieldOfView
        camera.zNear = imported.zNear
        camera.zFar = imported.zFar
        return camera
    }

    static func loopAnimations(in root: SCNNode) {
        root.enumerateHierarchy { node, _ in
            for key in node.animationKeys {
                guard let player = node.animationPlayer(forKey: key) else { continue }
                player.animation.repeatCount = .infinity
                player.play()
            }
        }
    }

    // Loads every picture of a look, decoded ahead so the first frame with them does not stall; nil when one is missing.
    static func pictures(_ files: [String: String], folder: String, log: Logger) async -> [String: UIImage]? {
        var loaded: [String: UIImage] = [:]
        for (atlas, file) in files {
            guard let url = url(for: file, folder: folder) else {
                log.error("\(file) is not in the app bundle")
                return nil
            }
            let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                guard let image = UIImage(contentsOfFile: url.path) else { return nil }
                return await image.byPreparingForDisplay() ?? image
            }.value
            guard let image else {
                log.error("\(file) did not load")
                return nil
            }
            loaded[atlas] = image
        }
        return loaded
    }

    // A room's files sit in one bundle folder; a path like "lightmaps/x.png" keeps its own folder inside it.
    static func url(for path: String, folder: String) -> URL? {
        let file = (path as NSString).lastPathComponent
        let name = (file as NSString).deletingPathExtension, ext = (file as NSString).pathExtension
        let inner = (path as NSString).deletingLastPathComponent
        let folders = inner.isEmpty ? [folder, nil] : ["\(folder)/\(inner)", inner, folder, nil]
        return folders.lazy.compactMap { Bundle.main.url(forResource: name, withExtension: ext, subdirectory: $0) }.first
    }
}
