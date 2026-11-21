//
//  ReviewSheetScene.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Metal
import RealityKit
import UIKit

// What the review page draws in 3D: the bare canvas, the paint on a see-through sheet that bends as the solver moves it, a soft shadow and the pale backdrop, all seen straight on with no perspective.
@MainActor
final class ReviewSheetScene {
    let root = Entity()
    let camera = Entity()

    private struct Vertex {
        var position: SIMD3<Float>
        var uv: SIMD2<Float>
    }

    private let sheet = ModelEntity()
    private let backdrop = ModelEntity()
    private let mesh: LowLevelMesh?

    private static let columns = SheetSolver.columns
    private static let rows = SheetSolver.rows
    private static let paintOrder: Int32 = 10
    private static let sortGroup = ModelSortGroup(depthPass: nil)
    private static let backdropDepth: Float = -15
    private static let redrawNudge: Float = 0.00001

    init(canvas: CGImage?, paint: CGImage?) {
        mesh = Self.makeMesh()
        buildCamera()
        addBackdrop()
        addShadow()
        addCanvas(canvas)
        addSheet(paint)
    }

    // Fits the view: `halfHeight` is half the height of what the camera sees, in sheet units (RealityKit's straight-on camera takes that half height as its scale).
    func layout(halfHeight: Float, aspect: Float) {
        camera.components[OrthographicCameraComponent.self]?.scale = halfHeight
        backdrop.scale = SIMD3(2 * halfHeight * aspect, 2 * halfHeight, 1)
    }

    // Moves the sheet's points to where the solver has them: `point(i)` is point i of the grid, row by row.
    func update(_ point: (Int) -> SIMD3<Float>) {
        guard let mesh else { return }
        mesh.withUnsafeMutableBytes(bufferIndex: 0) { raw in
            let vertices = raw.bindMemory(to: Vertex.self)
            for i in vertices.indices { vertices[i].position = point(i) }
        }
    }

    // Asks the page's 3D view to draw again. It only draws when something in the scene changes, and neither new sheet points nor a sheet at rest count, so the sheet is moved a hair (too little to see) on every frame the page runs.
    func redraw() {
        sheet.position.z = sheet.position.z == 0 ? Self.redrawNudge : 0
    }

    // MARK: - Building

    private func buildCamera() {
        var ortho = OrthographicCameraComponent()
        ortho.near = 0.1
        ortho.far = 30
        ortho.scale = 3
        camera.components.set(ortho)
        camera.position = SIMD3(0, 0, 10)
        root.addChild(camera)
    }

    private func addBackdrop() {
        var material = RealityRoomKit.flat()
        if let image = Self.backdropImage(), let texture = try? TextureResource(image: image, options: .init(semantic: .color)) {
            material.color = .init(tint: .white, texture: RealityRoomKit.texture(texture, clamp: true))
        }
        backdrop.components.set(ModelComponent(mesh: .generatePlane(width: 1, height: 1), materials: [material]))
        backdrop.position = SIMD3(0, 0, Self.backdropDepth)
        root.addChild(backdrop)
    }

    private func addShadow() {
        var material = RealityRoomKit.flat(.black)
        material.blending = .transparent(opacity: .init(scale: 0.12))
        material.writesDepth = false
        let size = SheetSolver.size + 0.3
        let shadow = ModelEntity(mesh: .generatePlane(width: size.x, height: size.y), materials: [material])
        shadow.position = SIMD3(0.06, -0.12, ReviewStage.canvasDepth - 0.3)
        root.addChild(shadow)
    }

    private func addCanvas(_ image: CGImage?) {
        var material = RealityRoomKit.flat()
        material.faceCulling = .none
        if let texture = image.flatMap(Self.texture(_:)) {
            material.color = .init(tint: .white, texture: RealityRoomKit.texture(texture, clamp: true))
        }
        let canvas = ModelEntity(mesh: .generatePlane(width: SheetSolver.size.x, height: SheetSolver.size.y), materials: [material])
        canvas.position = SIMD3(0, 0, ReviewStage.canvasDepth)
        root.addChild(canvas)
    }

    // The paint keeps its own see-through edges: the picture's alpha sets how much of the canvas shows through.
    private func addSheet(_ image: CGImage?) {
        var material = RealityRoomKit.flat()
        material.faceCulling = .none
        material.readsDepth = false
        material.writesDepth = false
        if let texture = image.flatMap(Self.texture(_:)) {
            material.color = .init(tint: .white, texture: RealityRoomKit.texture(texture, clamp: true))
            var alpha = RealityRoomKit.texture(texture, clamp: true)
            alpha.swizzle = MTLTextureSwizzleChannels(red: .alpha, green: .alpha, blue: .alpha, alpha: .alpha)
            material.blending = .transparent(opacity: .init(scale: 1, texture: alpha))
        } else {
            material.blending = .transparent(opacity: .init(scale: 0))
        }
        if let mesh, let resource = try? MeshResource(from: mesh) {
            sheet.components.set(ModelComponent(mesh: resource, materials: [material]))
        }
        sheet.components.set(ModelSortGroupComponent(group: Self.sortGroup, order: Self.paintOrder))
        root.addChild(sheet)
    }

    // A grid of points the size of the solver's, with the picture spread over it and the triangles that join them; every point starts flat on its rest place.
    private static func makeMesh() -> LowLevelMesh? {
        let count = columns * rows
        let indexCount = (columns - 1) * (rows - 1) * 6
        var descriptor = LowLevelMesh.Descriptor()
        descriptor.vertexCapacity = count
        descriptor.indexCapacity = indexCount
        descriptor.indexType = .uint16
        descriptor.vertexAttributes = [
            .init(semantic: .position, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.position)!),
            .init(semantic: .uv0, format: .float2, offset: MemoryLayout<Vertex>.offset(of: \.uv)!),
        ]
        descriptor.vertexLayouts = [.init(bufferIndex: 0, bufferStride: MemoryLayout<Vertex>.stride)]
        guard let mesh = try? LowLevelMesh(descriptor: descriptor) else { return nil }

        let size = SheetSolver.size
        mesh.withUnsafeMutableBytes(bufferIndex: 0) { raw in
            let vertices = raw.bindMemory(to: Vertex.self)
            for row in 0..<rows {
                for column in 0..<columns {
                    let u = Float(column) / Float(columns - 1), v = Float(row) / Float(rows - 1)
                    vertices[row * columns + column] = Vertex(position: SIMD3((u - 0.5) * size.x, (v - 0.5) * size.y, 0),
                                                              uv: SIMD2(u, 1 - v))
                }
            }
        }
        mesh.withUnsafeMutableIndices { raw in
            let indices = raw.bindMemory(to: UInt16.self)
            var k = 0
            for row in 0..<(rows - 1) {
                for column in 0..<(columns - 1) {
                    let a = UInt16(row * columns + column), b = a + 1
                    let c = a + UInt16(columns), d = c + 1
                    for index in [a, c, b, b, c, d] { indices[k] = index; k += 1 }
                }
            }
        }
        let reach = SIMD3<Float>(size.x * 1.5, size.y * 1.5, 2)
        mesh.parts.append(LowLevelMesh.Part(indexCount: indexCount, topology: .triangle, bounds: BoundingBox(min: -reach, max: reach)))
        return mesh
    }

    private static func texture(_ image: CGImage) -> TextureResource? {
        try? TextureResource(image: image, options: .init(semantic: .color))
    }

    private static func backdropImage() -> CGImage? {
        Toybox.image(width: 8, height: 256) { ctx in
            let colors = [CGColor(red: 1, green: 0.96, blue: 0.86, alpha: 1),
                          CGColor(red: 0.88, green: 0.97, blue: 0.84, alpha: 1)] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                                            locations: [0, 1]) else { return }
            ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
        }
    }
}
