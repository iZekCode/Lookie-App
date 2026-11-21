//
//  CanvasPhotoBooth.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import CoreImage
import Metal
import RealityKit
import UIKit
import simd

// Photographs the finished canvas head-on in a little booth: whole, bare canvas, and the paint alone on a clear background. It draws copies of the canvas and the paint offscreen, so the page keeps showing the easel.
@MainActor
struct CanvasPhotoBooth {
    let board: Entity
    let paint: Entity

    func photos(pixels width: CGFloat = 1920) -> CanvasPhotos? {
        guard let whole = photograph(board: true, paint: true, pixels: width),
              let canvas = photograph(board: true, paint: false, pixels: width),
              let onBlack = photograph(board: false, paint: true, background: .black, pixels: width),
              let onWhite = photograph(board: false, paint: true, background: .white, pixels: width),
              let blackLevel = backdropLevel(.black), let whiteLevel = backdropLevel(.white),
              let paint = PaintMatte.extract(onBlack: onBlack, onWhite: onWhite, blackLevel: blackLevel,
                                             whiteLevel: whiteLevel, floor: PaintMatte.sheenFloor) else { return nil }
        return CanvasPhotos(whole: whole, canvas: canvas, paint: paint)
    }

    private func backdropLevel(_ color: UIColor) -> Double? {
        photograph(board: false, paint: false, background: color, pixels: 16).flatMap(PaintMatte.level)
    }

    private func photograph(board showBoard: Bool, paint showPaint: Bool, background: UIColor = .black,
                            pixels width: CGFloat) -> CGImage? {
        let size = CanvasLayout.canvasSize
        let pixels = (Int(width), Int((width * CGFloat(size.y / size.x)).rounded()))
        guard let device = MTLCreateSystemDefaultDevice(), let renderer = try? RealityRenderer() else { return nil }
        let booth = Entity()
        if showBoard {
            let copy = board.clone(recursive: true)
            copy.transform = Transform(matrix: board.transformMatrix(relativeTo: nil))
            copy.isEnabled = true
            booth.addChild(copy)
        }
        if showPaint {
            let copy = paint.clone(recursive: true)
            copy.transform = Transform(matrix: paint.transformMatrix(relativeTo: nil))
            booth.addChild(copy)
        }
        let lens = Entity()
        var camera = OrthographicCameraComponent()
        camera.scale = size.y * 0.5 * 0.99
        camera.near = 0.1
        camera.far = 20
        lens.components.set(camera)
        lens.position = SIMD3(0, 0.1, 5)
        booth.addChild(lens)
        renderer.entities.append(booth)
        renderer.activeCamera = lens
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        background.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        renderer.cameraSettings.colorBackground = .color(.init(red: red, green: green, blue: blue, alpha: 1))
        renderer.cameraSettings.antialiasing = .multisample4X

        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba16Float, width: pixels.0, height: pixels.1, mipmapped: false)
        d.usage = [.renderTarget, .shaderRead, .shaderWrite]
        d.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: d) else { return nil }
        var done = false
        do {
            try renderer.updateAndRender(deltaTime: 0, cameraOutput: .init(.singleProjection(colorTexture: texture)),
                                         onComplete: { _ in done = true })
        } catch {
            return nil
        }
        let started = Date()
        while !done && Date().timeIntervalSince(started) < 5 { RunLoop.main.run(until: Date().addingTimeInterval(0.005)) }
        guard done, let space = CGColorSpace(name: CGColorSpace.extendedLinearDisplayP3),
              let image = CIImage(mtlTexture: texture, options: [.colorSpace: space]) else { return nil }
        let upright = image.transformed(by: CGAffineTransform(scaleX: 1, y: -1).translatedBy(x: 0, y: -CGFloat(pixels.1)))
        return CIContext().createCGImage(upright, from: upright.extent, format: .RGBA8,
                                         colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
    }
}
