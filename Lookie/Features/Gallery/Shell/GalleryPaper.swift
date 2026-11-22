//
//  GalleryPaper.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import UIKit

// The paper of one frame in the gallery rooms: shows a picture, or blank white paper when there is none.
@MainActor
final class GalleryPaper {
    private(set) var material: UnlitMaterial
    private(set) var models: [ModelEntity] = []
    private(set) var image: UIImage?

    init(mirrored: Bool = false) {
        var material = RealityRoomKit.flat()
        material.faceCulling = .none
        if mirrored { material.textureCoordinateTransform = .init(offset: [1, 0], scale: [-1, 1]) }
        self.material = material
    }

    // Lays this paper on these meshes, in place of what they showed before.
    func cover(_ model: ModelEntity) {
        models.append(model)
        RealityRoomKit.setMaterial(material, on: model)
    }

    // Makes the paper draw over everything at a lower order, the floor included.
    func float() {
        material.readsDepth = false
        material.writesDepth = false
        material.blending = .transparent(opacity: 1.0)
        apply()
    }

    func show(_ image: UIImage?) {
        self.image = image
        let texture = image.flatMap(RealityRoomKit.texture(of:)).map { RealityRoomKit.texture($0) }
        material.color = .init(tint: .white, texture: texture)
        apply()
    }

    private func apply() {
        for model in models { RealityRoomKit.setMaterial(material, on: model) }
    }
}
