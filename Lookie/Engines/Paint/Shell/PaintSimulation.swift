//
//  PaintSimulation.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import Foundation
import Metal
import simd

// What one brush dab sends to the GPU. It must match `PaintStamp` in PaintShaders.metal.
private struct PaintStamp {
    var segment: SIMD4<Float>
    var color: SIMD4<Float>
    var brush: SIMD4<Float>
    var motion: SIMD4<Float>
    var shape: SIMD4<Float>
    var extra: SIMD4<Float>
}

// The tuning numbers sent to the GPU every step. It must match `PaintParams` in PaintShaders.metal.
private struct PaintParams {
    var frame: SIMD4<Float>
    var size: SIMD4<Float>
    var tune: SIMD4<Float>
    var shade: SIMD4<Float>
    var canvas: SIMD4<Float>
    var light: SIMD4<Float>
    var shadow: SIMD4<Float>
}

// The four pictures the paint is shaded into every step: colour, glow, bumps and shine. Whoever shows the paint hands them over.
struct PaintPictures {
    var albedo: MTLTexture
    var glow: MTLTexture
    var normal: MTLTexture
    var roughness: MTLTexture
}

// Wet oil paint simulated on the GPU, without showing it: dabs, dragging, mixing, drying, undo, and the shading of the colour, a lit normal map and shadows under thick paint into the pictures of whoever shows it (the SceneKit `PaintLayer` or the RealityKit `RealityPaintLayer`).
final class PaintSimulation {

    // MARK: Tuning

    private static let dryRate: Float = 3.0
    private static let leveling: Float = 0.35
    private static let damping: Float = 5
    private static let gravity: Float = 260
    private static let sagThickness: Float = 0.9
    private static let normalStrength: Float = 20
    private static let cavity: Float = 3
    private static let reliefHeight: Float = 0.12
    private static let bodyHeight: Float = 0.15
    private static let weaveDepth: Float = 0.012
    private static let grainHeight: Float = 0.02
    private static let maxStamps = 256
    private static let drySpeed: ClosedRange<Float> = 2.5...7
    private static let maxDryness: Float = 0
    // How much one full pass of the frog takes (as a power of e), and how much a second of standing still takes.
    private static let wipePerPass: Float = 6
    private static let wipePerSecond: Float = 12

    // MARK: Shadow under thick paint (the key light shines from above the canvas, see EaselScene.keyPosition)

    private static let lightRise: Float = 6.0 / 7.0
    private static let shadowGain: Float = 6
    private static let shadowDarkness: Float = 0.75
    private static let shadowStep: Float = 1.2
    private static let shadowSoftness: Float = 2.5
    private static let dryClearCoat: Float = 0.04

    let width: Int
    let height: Int
    private let worldPerTexel: Float
    private let topLeft: SIMD2<Float>
    private let weaveThreadPitch: Float
    private let commandQueue: MTLCommandQueue?
    private let stepPipeline: MTLComputePipelineState?
    private let shadePipeline: MTLComputePipelineState?
    private let mapPipeline: MTLComputePipelineState?
    private var paint: [MTLTexture] = []
    private var flow: [MTLTexture] = []
    private var current = 0
    private var stamps: [PaintStamp] = []
    private var needsClear = true
    private var settleTime: Float = 0
    private var undoSteps: [UndoStep] = []
    private var undoQueue: [UndoRequest] = []
    private let undoFiles = PaintUndoFiles()
    private var nextUndoID = 0
    private var resumed: PaintCopy?
    private(set) var revision = 0
    let device: MTLDevice?
    private(set) var isAvailable = false
    private(set) var overCamera = false
    // Turned on while someone needs `paintMap`; the map then follows every step, a moment later.
    var makesMap = false {
        didSet {
            guard makesMap, !oldValue else { return }
            forgetMaps()
            redraw()
        }
    }
    private var mapsOnTheWay: [MapOnTheWay] = []
    private var newestMap: PaintMap?
    private var mapsCountAfter = -1

    // Shades the paint again on the next step even if nothing changed (after the way it is shown changed).
    func redraw() {
        settleTime = max(settleTime, 0.1)
    }

    // Paint over the camera picture is shaded thinner and flat; the change shows on the next step.
    func setOverCamera(_ over: Bool) {
        guard over != overCamera else { return }
        overCamera = over
        settleTime = max(settleTime, 0.1)
    }

    // Shades the paint once more right now, the normal way (not thinned for the camera), and waits for the GPU, then puts the camera setting back.
    func shadeForPhoto(into pictures: PaintPictures, then: (MTLCommandBuffer) -> Void = { _ in }) {
        let wasOverCamera = overCamera
        overCamera = false
        settleTime = max(settleTime, 0.1)
        simulate(dt: 0, into: { _ in pictures }, then: then, waiting: true)
        overCamera = wasOverCamera
        settleTime = max(settleTime, 0.1)
    }

    var undoCount: Int { undoSteps.count }

    // One remembered canvas: its copy lives in files, and `written` opens once they are all on disk.
    private final class UndoStep {
        let id: Int
        var blank = false
        var saved = false
        let written = DispatchGroup()

        init(id: Int) { self.id = id }
    }

    // A copy being read back from disk for a restore; `ready` turns true on the main thread when it is in memory.
    private final class UndoLoad {
        var buffer: MTLBuffer?
        var started = false
        var ready = false
        var failed = false
    }

    private enum UndoRequest {
        case save(UndoStep)
        case restore(UndoStep, UndoLoad)
    }

    private static let undoTextureCount = 2

    deinit { undoFiles.removeAll() }

    init(center: SIMD2<Float>, size: SIMD2<Float>, pixelsAcross: Int = PaintSimulation.defaultResolution,
         weaveThreadPitch: Float = PaintSimulation.defaultWeaveThreadPitch) {
        width = pixelsAcross
        height = Int((Float(pixelsAcross) * size.y / size.x).rounded())
        worldPerTexel = size.x / Float(width)
        self.weaveThreadPitch = weaveThreadPitch
        topLeft = SIMD2(center.x - size.x * 0.5, center.y + size.y * 0.5)

        let device = MTLCreateSystemDefaultDevice()
        self.device = device
        commandQueue = device?.makeCommandQueue()
        let library = device?.makeDefaultLibrary()
        stepPipeline = library?.makeFunction(name: "paintStep").flatMap { try? device?.makeComputePipelineState(function: $0) }
        shadePipeline = library?.makeFunction(name: "paintShade").flatMap { try? device?.makeComputePipelineState(function: $0) }
        mapPipeline = library?.makeFunction(name: "paintMap").flatMap { try? device?.makeComputePipelineState(function: $0) }
        guard device != nil, stepPipeline != nil, shadePipeline != nil else { return }
        paint = (0..<2).compactMap { _ in makeTexture(.rgba16Float) }
        flow = (0..<2).compactMap { _ in makeTexture(.rgba16Float) }
        isAvailable = paint.count == 2 && flow.count == 2
    }

    // A GPU picture the size of the paint that shaders can read and write.
    func makeTexture(_ format: MTLPixelFormat) -> MTLTexture? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width, height: height, mipmapped: false)
        d.usage = [.shaderRead, .shaderWrite]
        d.storageMode = .private
        return device?.makeTexture(descriptor: d)
    }

    nonisolated static let defaultResolution = 2048
    static let defaultWeaveThreadPitch: Float = 0.2 / 32

    // MARK: Painting

    func stamp(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, color paint: SIMD3<Float>,
               speed: Float, seed: Float, style: BrushStyle = .brush, drag moved: SIMD2<Float>? = nil) {
        guard stamps.count < Self.maxStamps else { return }
        let len = simd_length(moved ?? b - a)
        let moving = smoothStep(0.002, 0.02, len)
        let amount = style.amount ?? 0.03 + (0.3 - 0.03) * moving
        let dry = smoothStep(Self.drySpeed.lowerBound, Self.drySpeed.upperBound, speed) * Self.maxDryness * style.bristles
        let drag = texelVelocity(moved ?? b - a)
        stamps.append(PaintStamp(segment: SIMD4(a.x, a.y, b.x, b.y),
                                 color: SIMD4(paint.x, paint.y, paint.z, 0),
                                 brush: SIMD4(radius, amount, dry, seed),
                                 motion: SIMD4(drag.x, drag.y, 0, style.push),
                                 shape: SIMD4(style.nibAngle, style.nibAspect, style.bristles, style.watery),
                                 extra: SIMD4(style.knife, style.impasto, style.runs, style.blend)))
        settleTime = max(settleTime, 5 + style.watery * 3)
    }

    func erase(at center: SIMD2<Float>, radius: Float, dt: Float) {
        guard stamps.count < Self.maxStamps else { return }
        stamps.append(PaintStamp(segment: SIMD4(center.x, center.y, center.x, center.y),
                                 color: SIMD4(0, 0, 0, 1),
                                 brush: SIMD4(radius, 0, 0, 0),
                                 motion: SIMD4(0, 0, min(1, dt * 10), 0),
                                 shape: SIMD4(0, 1, 0, 0), extra: .zero))
        settleTime = max(settleTime, 5)
    }

    // Takes paint off along the whole way from a to b, evenly over the full width.
    func wipe(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, dt: Float) {
        guard stamps.count < Self.maxStamps else { return }
        stamps.append(PaintStamp(segment: SIMD4(a.x, a.y, b.x, b.y),
                                 color: SIMD4(0, 0, 0, 3),
                                 brush: SIMD4(radius, 0, 0, 0),
                                 motion: SIMD4(Self.wipePerPass, Self.wipePerSecond * dt, 0, 0),
                                 shape: SIMD4(0, 1, 0, 0), extra: .zero))
        settleTime = max(settleTime, 5)
    }

    func recolor(at center: SIMD2<Float>, radius: Float, color paint: SIMD3<Float>) {
        guard stamps.count < Self.maxStamps else { return }
        stamps.append(PaintStamp(segment: SIMD4(center.x, center.y, center.x, center.y),
                                 color: SIMD4(paint.x, paint.y, paint.z, 2),
                                 brush: SIMD4(radius, 0, 0, 0),
                                 motion: .zero,
                                 shape: SIMD4(0, 1, 0, 0), extra: .zero))
        settleTime = max(settleTime, 1)
    }

    func clear() {
        needsClear = true
        resumed = nil
        forgetMaps()
        stamps.removeAll()
        undoQueue.removeAll()
        undoSteps.removeAll()
        undoFiles.removeAll()
    }

    // MARK: Undo

    @discardableResult
    func saveUndoPoint() -> Bool {
        guard isAvailable, undoFiles.reserve() else { return false }
        let step = UndoStep(id: nextUndoID)
        nextUndoID += 1
        undoSteps.append(step)
        undoQueue.append(.save(step))
        return true
    }

    @discardableResult
    func undo() -> Bool {
        guard isAvailable, let step = undoSteps.popLast() else { return false }
        undoQueue.append(.restore(step, UndoLoad()))
        forgetMaps()
        return true
    }

    private var undoTextureLength: Int { width * height * 8 }

    private func liveState() -> [MTLTexture]? {
        guard paint.count == 2, flow.count == 2 else { return nil }
        return [paint[current], flow[current]]
    }

    private func startLoading(_ step: UndoStep, into load: UndoLoad) {
        let length = undoTextureLength
        let count = Self.undoTextureCount
        load.started = true
        guard step.saved, let buffer = device?.makeBuffer(length: length * count, options: .storageModeShared) else {
            load.ready = true
            load.failed = step.saved
            return
        }
        load.buffer = buffer
        let files = undoFiles
        let bytes = PaintUndoFiles.Bytes(pointer: buffer.contents())
        DispatchQueue.global(qos: .userInitiated).async {
            step.written.wait()
            let loaded = files.load(into: bytes, textureLength: length, count: count, step: step.id)
            files.remove(step: step.id, count: count)
            DispatchQueue.main.async {
                load.failed = !loaded
                load.ready = true
            }
        }
    }

    // Runs the save and restore requests in the order they came, before this frame's paint is simulated. False when a restore is still being read from disk: the frame waits and the paint stays queued.
    private func runUndoRequests(on buffer: MTLCommandBuffer) -> Bool {
        while let request = undoQueue.first {
            if case .restore(let step, let load) = request {
                if undoQueue.dropFirst().contains(where: { if case .restore = $0 { true } else { false } }) {
                    undoQueue.removeFirst()
                    discard(step)
                    continue
                }
                if !load.started { startLoading(step, into: load) }
                guard load.ready else { return false }
            }
            undoQueue.removeFirst()
            guard let live = liveState(), let blit = buffer.makeBlitCommandEncoder() else { continue }
            switch request {
            case .save(let step):
                save(step, from: live, with: blit, on: buffer)
            case .restore(let step, let load):
                restore(step, load, into: live, with: blit)
            }
            blit.endEncoding()
        }
        return true
    }

    private func discard(_ step: UndoStep) {
        guard step.saved else { return }
        let files = undoFiles
        let count = Self.undoTextureCount
        DispatchQueue.global(qos: .utility).async {
            step.written.wait()
            files.remove(step: step.id, count: count)
        }
    }

    private func save(_ step: UndoStep, from live: [MTLTexture], with blit: MTLBlitCommandEncoder, on commands: MTLCommandBuffer) {
        let length = undoTextureLength
        guard !needsClear, let device,
              let staging = device.makeBuffer(length: length * live.count, options: .storageModeShared) else {
            step.blank = needsClear
            undoFiles.cancel()
            return
        }
        for (index, texture) in live.enumerated() {
            blit.copy(from: texture, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                      sourceSize: MTLSize(width: width, height: height, depth: 1), to: staging,
                      destinationOffset: index * length, destinationBytesPerRow: width * 8,
                      destinationBytesPerImage: length)
        }
        step.saved = true
        step.written.enter()
        let files = undoFiles
        let bytes = PaintUndoFiles.Bytes(pointer: staging.contents())
        let count = live.count
        let id = step.id
        commands.addCompletedHandler { _ in
            DispatchQueue.global(qos: .utility).async {
                files.save(bytes, textureLength: length, count: count, step: id)
                withExtendedLifetime(staging) { step.written.leave() }
            }
        }
    }

    private func restore(_ step: UndoStep, _ load: UndoLoad, into live: [MTLTexture], with blit: MTLBlitCommandEncoder) {
        stamps.removeAll()
        settleTime = max(settleTime, 1)
        if step.blank {
            needsClear = true
            return
        }
        guard !load.failed, let staging = load.buffer else { return }
        fill(live, from: staging, with: blit)
    }

    // MARK: Keeping the paint for later

    // Asks the GPU for a copy of the paint as it is now and hands it over, off the main thread, once it is ready (nil when the GPU failed). False when there is nothing to copy, or an undo is still on its way.
    func copyPaint(_ done: @escaping @Sendable (PaintCopy?) -> Void) -> Bool {
        guard !needsClear, resumed == nil, undoQueue.isEmpty, let live = liveState(),
              let copy = PaintCopy(width: width, height: height, device: device),
              let commands = commandQueue?.makeCommandBuffer(), let blit = commands.makeBlitCommandEncoder() else { return false }
        for (index, texture) in live.enumerated() {
            blit.copy(from: texture, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                      sourceSize: MTLSize(width: width, height: height, depth: 1), to: copy.buffer,
                      destinationOffset: index * copy.textureLength, destinationBytesPerRow: width * 8,
                      destinationBytesPerImage: copy.textureLength)
        }
        blit.endEncoding()
        commands.addCompletedHandler { finished in done(finished.status == .completed ? copy : nil) }
        commands.commit()
        return true
    }

    // Puts earlier paint on an empty canvas; it lands there with the next step. False when it is of another size.
    func resume(_ copy: PaintCopy) -> Bool {
        guard isAvailable, copy.width == width, copy.height == height else { return false }
        resumed = copy
        forgetMaps()
        settleTime = max(settleTime, 1)
        return true
    }

    private func layResumedPaint(on commands: MTLCommandBuffer) {
        guard let copy = resumed, let live = liveState(), let blit = commands.makeBlitCommandEncoder() else { return }
        fill(live, from: copy.buffer, with: blit)
        blit.endEncoding()
        resumed = nil
        needsClear = false
    }

    private func fill(_ textures: [MTLTexture], from buffer: MTLBuffer, with blit: MTLBlitCommandEncoder) {
        let length = undoTextureLength
        for (index, texture) in textures.enumerated() {
            blit.copy(from: buffer, sourceOffset: index * length, sourceBytesPerRow: width * 8,
                      sourceBytesPerImage: length, sourceSize: MTLSize(width: width, height: height, depth: 1),
                      to: texture, destinationSlice: 0, destinationLevel: 0,
                      destinationOrigin: MTLOrigin(x: 0, y: 0, z: 0))
        }
    }

    private var lastDT: Float = 1.0 / 60
    private func texelVelocity(_ d: SIMD2<Float>) -> SIMD2<Float> {
        var v = SIMD2(d.x, -d.y) / worldPerTexel / max(lastDT, 1.0 / 240)
        let speed = simd_length(v)
        if speed > 900 { v *= 900 / speed }
        return v
    }

    // MARK: Where paint is left

    private struct MapOnTheWay {
        var revision: Int
        var buffer: MTLBuffer
        var commands: MTLCommandBuffer
    }

    private var mapTile: Int { max(width / 128, 1) }
    private var mapColumns: Int { (width + mapTile - 1) / mapTile }
    private var mapRows: Int { (height + mapTile - 1) / mapTile }

    // The newest map the GPU has finished; nil until the first one is there, and again after an undo or a clear until the paint is back in place.
    var paintMap: PaintMap? {
        while let next = mapsOnTheWay.first, next.commands.status == .completed || next.commands.status == .error {
            mapsOnTheWay.removeFirst()
            guard next.commands.status == .completed, next.revision > mapsCountAfter else { continue }
            let bytes = UnsafeRawBufferPointer(start: next.buffer.contents(), count: mapColumns * mapRows)
            newestMap = PaintMap(revision: next.revision, columns: mapColumns, painted: bytes.map { $0 != 0 },
                                 topLeft: topLeft, tile: Float(mapTile) * worldPerTexel)
        }
        return newestMap
    }

    private func forgetMaps() {
        newestMap = nil
        mapsCountAfter = revision
    }

    private func makeMap(of texture: MTLTexture, with encoder: MTLComputeCommandEncoder, on commands: MTLCommandBuffer) {
        guard makesMap else { return }
        guard mapsOnTheWay.count < 3 else {
            settleTime = max(settleTime, 0.1)
            return
        }
        guard let mapPipeline,
              let buffer = device?.makeBuffer(length: mapColumns * mapRows, options: .storageModeShared) else { return }
        var shape = SIMD4<UInt32>(UInt32(mapColumns), UInt32(mapRows), UInt32(mapTile), 0)
        encoder.setComputePipelineState(mapPipeline)
        encoder.setTexture(texture, index: 0)
        encoder.setBuffer(buffer, offset: 0, index: 0)
        encoder.setBytes(&shape, length: MemoryLayout<SIMD4<UInt32>>.stride, index: 1)
        encoder.dispatchThreadgroups(MTLSize(width: (mapColumns + 7) / 8, height: (mapRows + 7) / 8, depth: 1),
                                     threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1))
        mapsOnTheWay.append(MapOnTheWay(revision: revision + 1, buffer: buffer, commands: commands))
    }

    // MARK: Per frame

    // Moves the paint one step and shades it into the pictures `target` hands over for this step's commands.
    // `then` adds more work on the same commands once the pictures are shaded, only on a step that shaded them.
    func update(dt: Float, into target: (MTLCommandBuffer) -> PaintPictures?, then: (MTLCommandBuffer) -> Void = { _ in }) {
        lastDT = dt
        simulate(dt: dt, into: target, then: then)
    }

    private func simulate(dt: Float, into target: (MTLCommandBuffer) -> PaintPictures?, then: (MTLCommandBuffer) -> Void = { _ in },
                          waiting: Bool = false) {
        guard needsClear || !stamps.isEmpty || settleTime > 0 || !undoQueue.isEmpty else { return }
        settleTime -= dt
        guard let commandQueue, let stepPipeline, let shadePipeline, paint.count == 2, flow.count == 2,
              let buffer = commandQueue.makeCommandBuffer() else { return }
        layResumedPaint(on: buffer)
        guard runUndoRequests(on: buffer) else {
            buffer.commit()
            return
        }
        guard let pictures = target(buffer), let encoder = buffer.makeComputeCommandEncoder() else { return }

        var params = PaintParams(
            frame: SIMD4(topLeft.x, topLeft.y, worldPerTexel, dt),
            size: SIMD4(Float(width), Float(height), Float(stamps.count), needsClear ? 1 : 0),
            tune: SIMD4(Self.dryRate, Self.leveling, Self.damping, Self.gravity),
            shade: SIMD4(Self.normalStrength, Self.cavity, Self.reliefHeight, Self.bodyHeight),
            canvas: SIMD4(weaveThreadPitch / worldPerTexel, Self.weaveDepth, Self.grainHeight, overCamera ? 1 : 0),
            light: SIMD4(0, -1, Self.lightRise, Self.shadowGain),
            shadow: SIMD4(Self.shadowDarkness, Self.shadowStep, Self.shadowSoftness, Self.sagThickness))
        let stampData = stamps.isEmpty
            ? [PaintStamp(segment: .zero, color: .zero, brush: .zero, motion: .zero, shape: .zero, extra: .zero)]
            : stamps
        guard let stampBuffer = stampData.withUnsafeBytes({ device?.makeBuffer(bytes: $0.baseAddress!, length: $0.count) })
        else { encoder.endEncoding(); return }

        let groupSize = MTLSize(width: 16, height: 16, depth: 1)
        let groups = MTLSize(width: (width + 15) / 16, height: (height + 15) / 16, depth: 1)
        let next = 1 - current

        encoder.setComputePipelineState(stepPipeline)
        encoder.setTexture(paint[current], index: 0)
        encoder.setTexture(flow[current], index: 1)
        encoder.setTexture(paint[next], index: 2)
        encoder.setTexture(flow[next], index: 3)
        encoder.setBytes(&params, length: MemoryLayout<PaintParams>.stride, index: 0)
        encoder.setBuffer(stampBuffer, offset: 0, index: 1)
        encoder.dispatchThreadgroups(groups, threadsPerThreadgroup: groupSize)

        encoder.setComputePipelineState(shadePipeline)
        encoder.setTexture(paint[next], index: 0)
        encoder.setTexture(flow[next], index: 1)
        encoder.setTexture(pictures.albedo, index: 2)
        encoder.setTexture(pictures.normal, index: 3)
        encoder.setTexture(pictures.roughness, index: 4)
        encoder.setTexture(pictures.glow, index: 5)
        encoder.setBytes(&params, length: MemoryLayout<PaintParams>.stride, index: 0)
        encoder.dispatchThreadgroups(groups, threadsPerThreadgroup: groupSize)

        makeMap(of: paint[next], with: encoder, on: buffer)
        encoder.endEncoding()
        then(buffer)
        buffer.commit()
        if waiting { buffer.waitUntilCompleted() }
        current = next
        revision += 1
        stamps.removeAll(keepingCapacity: true)
        needsClear = false
    }
}
