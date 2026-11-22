//
//  RealityRoomKit.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import os
import RealityKit
import UIKit

// The small jobs every baked room drawn with RealityKit needs: load the file, show baked pictures without light, turn pictures into textures and loop the animals.
@MainActor
enum RealityRoomKit {
    // Reads a room file, which takes a moment; nil when it cannot be read.
    static func load(_ url: URL, log: Logger) async -> Entity? {
        let started = Date()
        do {
            let entity = try await Entity(contentsOf: url)
            log.info("\(url.lastPathComponent) loaded in \(Date().timeIntervalSince(started)) s")
            return entity
        } catch {
            log.error("\(url.lastPathComponent) did not load: \(error)")
            return nil
        }
    }

    // A material that shows its colour or picture exactly as it is, with no light and no tone change.
    static func flat(_ color: UIColor = .white, texture: MaterialParameters.Texture? = nil) -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: color, texture: texture)
        return material
    }

    // The baked picture of a material from a room file, read with smooth filtering; with `clamp` its edges do not wrap round.
    static func flat(from material: any Material, clamp: Bool = false) -> UnlitMaterial {
        guard let pbr = material as? PhysicallyBasedMaterial, let resource = pbr.baseColor.texture?.resource else {
            return flat()
        }
        return flat(texture: texture(resource, clamp: clamp))
    }

    static func texture(_ resource: TextureResource, clamp: Bool = false) -> MaterialParameters.Texture {
        let descriptor = MTLSamplerDescriptor()
        descriptor.minFilter = .linear
        descriptor.magFilter = .linear
        descriptor.mipFilter = .linear
        let wrap: MTLSamplerAddressMode = clamp ? .clampToEdge : .repeat
        descriptor.sAddressMode = wrap
        descriptor.tAddressMode = wrap
        return .init(resource, sampler: .init(descriptor))
    }

    // A texture of a picture for colour; nil when the picture has no pixels to read.
    static func texture(of image: UIImage) -> TextureResource? {
        guard let cgImage = cgImage(of: image) else { return nil }
        return try? TextureResource(image: cgImage, options: .init(semantic: .color))
    }

    static func cgImage(of image: UIImage) -> CGImage? {
        if let cgImage = image.cgImage, image.imageOrientation == .up { return cgImage }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in image.draw(at: .zero) }.cgImage
    }

    // Shows every baked material in a room flat, with no light, and marks its mesh with the picture's name; `atlasOf` gives the picture for a material's name, or nil when it is not a baked one. Gives back the pictures it found.
    @discardableResult
    static func prepareBaked(in room: Entity, atlasOf: (String) -> String?) -> Set<String> {
        BakedAtlasComponent.registerComponent()
        var found = Set<String>()
        for model in models(in: room) {
            guard var materials = model.model?.materials else { continue }
            var atlas: String?
            var indices: [Int] = []
            for (index, material) in materials.enumerated() {
                guard let name = material.name, let picture = atlasOf(name) else { continue }
                materials[index] = flat(from: material, clamp: true)
                atlas = picture
                indices.append(index)
            }
            guard let atlas else { continue }
            found.insert(atlas)
            model.model?.materials = materials
            model.components.set(BakedAtlasComponent(atlas: atlas, indices: indices))
        }
        return found
    }

    // Turns a time of day's baked pictures into textures; nil when one cannot be read.
    static func textures(_ pictures: [String: UIImage]) -> [String: TextureResource]? {
        var textures: [String: TextureResource] = [:]
        for (atlas, image) in pictures {
            guard let texture = texture(of: image) else { return nil }
            textures[atlas] = texture
        }
        return textures
    }

    // Puts these baked pictures on every marked mesh under this entity.
    static func swapBaked(_ textures: [String: TextureResource], in entity: Entity) {
        for model in models(in: entity) {
            guard let mark = model.components[BakedAtlasComponent.self], let picture = textures[mark.atlas],
                  var materials = model.model?.materials else { continue }
            for index in mark.indices where materials.indices.contains(index) {
                materials[index] = flat(texture: texture(picture, clamp: true))
            }
            model.model?.materials = materials
        }
    }

    // Meshes that keep the room file's own lit material (the animals, the water), as opposed to the flat baked ones.
    static func litModels(in entity: Entity) -> [ModelEntity] {
        models(in: entity).filter { $0.model?.materials.contains { $0 is PhysicallyBasedMaterial } == true }
    }

    static func removeCameras(in room: Entity, keeping kept: Entity? = nil) {
        var cameras: [Entity] = []
        visit(room) { if $0.components[PerspectiveCameraComponent.self] != nil, $0 !== kept { cameras.append($0) } }
        cameras.forEach { $0.removeFromParent() }
    }

    // Plays every animation in the file over and over.
    static func loopAnimations(in entity: Entity) {
        for animation in entity.availableAnimations {
            entity.playAnimation(animation.repeat())
        }
    }

    // Every entity under this one (itself included) that draws a mesh.
    static func models(in entity: Entity) -> [ModelEntity] {
        var found: [ModelEntity] = []
        visit(entity) { if let model = $0 as? ModelEntity { found.append(model) } }
        return found
    }

    static func visit(_ entity: Entity, _ body: (Entity) -> Void) {
        body(entity)
        for child in entity.children { visit(child, body) }
    }

    static func setMaterial(_ material: any Material, on model: ModelEntity) {
        let count = max(1, model.model?.materials.count ?? 1)
        model.model?.materials = Array(repeating: material, count: count)
    }
}
