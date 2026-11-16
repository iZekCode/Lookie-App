//
//  PaintLayer.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import SceneKit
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
    var nca: SIMD4<Float> = .zero
}

// The tuning numbers sent to the GPU every step. It must match `PaintParams` in PaintShaders.metal.
private struct PaintParams {
    var frame: SIMD4<Float>
    var size: SIMD4<Float>
    var tune: SIMD4<Float>
    var shade: SIMD4<Float>
    var canvas: SIMD4<Float>
    var nca: SIMD4<Float>
    var ncaShade: SIMD4<Float>
    var ncaPatch: SIMD4<Float>
    var ncaSpeed: SIMD4<Float>
}

// Wet oil paint on the canvas, simulated on the GPU: dabs, dragging, mixing, dripping, drying and a lit normal map.
final class PaintLayer {
    let node = SCNNode()
    let gpuMeter = GPUTimeMeter()

    // MARK: Tuning

    private static let dryRate: Float = 3.0
    private static let leveling: Float = 2
    private static let damping: Float = 5
    private static let gravity: Float = 260
    private static let normalStrength: Float = 20
    private static let cavity: Float = 3
    static let emission: CGFloat = 0.6
    private static let reliefHeight: Float = 0.12
    private static let bodyHeight: Float = 0.15
    private static let weaveDepth: Float = 0.012
    private static let grainHeight: Float = 0.02
    private static let maxStamps = 256

    // MARK: NCA texture brushes (the numbers must match the training run behind nca.bin)

    private static let ncaWeightFile = "nca"
    private static let ncaModelCount = 6
    private static let ncaWeightCount = 5856
    private static let ncaStride: Float = 1
    private static let ncaJitter: Float = 0
    private static let ncaDT: Float = 1
    private static let ncaFireRate: Float = 0.5
    private static let ncaHeight: Float = 0.2
    private static let ncaColor: Float = 1.0
    private static let ncaLifePerSecond: Float = 0.3
    private static let ncaPatchSize: Float = 0.8
    private static let ncaPatchEdge = SIMD2<Float>(0.02, 0.2)
    private static let ncaPatchBias: Float = 0.05
    private static let ncaSlowSpeed: Float = 0.4
    private static let ncaFastSpeed: Float = 8

    private let width: Int
    private let height: Int
    private let worldPerTexel: Float
    private let topLeft: SIMD2<Float>
    private let weaveThreadPitch: Float
    private let device: MTLDevice?
    private let commandQueue: MTLCommandQueue?
    private let stepPipeline: MTLComputePipelineState?
    private let shadePipeline: MTLComputePipelineState?
    private let ncaPipeline: MTLComputePipelineState?
    private let ncaWeights: MTLBuffer?
    private let ncaMeans: MTLBuffer?
    private let ncaLoaded: Bool
    private var paint: [MTLTexture] = []
    private var flow: [MTLTexture] = []
    private var current = 0
    private var ncaA: [MTLTexture] = []
    private var ncaB: [MTLTexture] = []
    private var ncaC: [MTLTexture] = []
    private var ncaLife: [MTLTexture] = []
    private var ncaCurrent = 0
    private var ncaUsed = false
    private var frameNumber: UInt32 = 0
    private var albedo: MTLTexture?
    private var glow: MTLTexture?
    private var normalMap: MTLTexture?
    private var roughness: MTLTexture?
    private var stamps: [PaintStamp] = []
    private var needsClear = true
    private var settleTime: Float = 0
    private var undoSteps: [UndoStep] = []
    private var undoQueue: [UndoRequest] = []
    private let undoFiles = PaintUndoFiles()
    private var nextUndoID = 0
    private let surface: SCNNode
    private var material: SCNMaterial?
    var emission: CGFloat = PaintLayer.emission {
        didSet { material?.emission.intensity = emission }
    }
    private(set) var isAvailable = false
    private var overCamera = false

    // Over the camera picture the paint drops its white film, glow and gloss, so it sits in the picture instead of on a sticker.
    func setOverCamera(_ over: Bool) {
        guard over != overCamera else { return }
        overCamera = over
        emission = over ? 0.12 : Self.emission
        material?.clearCoat.contents = NSNumber(value: over ? 0.08 : 0.3)
        settleTime = max(settleTime, 0.1)
    }

    // How many strokes can still be taken back; changes at once, the GPU catches up on the next frame.
    var undoCount: Int { undoSteps.count }

    // One remembered canvas: its copy lives in files, and `written` opens once they are all on disk.
    private final class UndoStep {
        let id: Int
        var blank = false
        var ncaUsed = false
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

    private static let undoTextureCount = 6

    deinit { undoFiles.removeAll() }

    init(center: SIMD2<Float>, size: SIMD2<Float>, z: Float, pixelsAcross: Int = PaintLayer.defaultResolution,
         weaveThreadPitch: Float = PaintLayer.defaultWeaveThreadPitch) {
        width = pixelsAcross
        height = Int((Float(pixelsAcross) * size.y / size.x).rounded())
        worldPerTexel = size.x / Float(width)
        self.weaveThreadPitch = weaveThreadPitch
        topLeft = SIMD2(center.x - size.x * 0.5, center.y + size.y * 0.5)

        let plane = SCNPlane(width: CGFloat(size.x), height: CGFloat(size.y))
        surface = SCNNode(geometry: plane)
        surface.simdPosition = SIMD3(center.x, center.y, z)
        surface.castsShadow = false
        node.addChildNode(surface)

        let device = MTLCreateSystemDefaultDevice()
        self.device = device
        commandQueue = device?.makeCommandQueue()
        let library = device?.makeDefaultLibrary()
        stepPipeline = library?.makeFunction(name: "paintStep").flatMap { try? device?.makeComputePipelineState(function: $0) }
        shadePipeline = library?.makeFunction(name: "paintShade").flatMap { try? device?.makeComputePipelineState(function: $0) }
        ncaPipeline = library?.makeFunction(name: "ncaStep").flatMap { try? device?.makeComputePipelineState(function: $0) }
        guard let device, stepPipeline != nil, shadePipeline != nil, ncaPipeline != nil else {
            ncaWeights = nil
            ncaMeans = nil
            ncaLoaded = false
            surface.isHidden = true
            return
        }

        func texture(_ format: MTLPixelFormat) -> MTLTexture? {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width, height: height,
                                                             mipmapped: false)
            d.usage = [.shaderRead, .shaderWrite]
            d.storageMode = .private
            return device.makeTexture(descriptor: d)
        }
        let trained = Self.loadNCAWeights(device)
        ncaLoaded = trained != nil
        ncaWeights = trained?.weights ?? device.makeBuffer(length: Self.ncaModelCount * Self.ncaWeightCount * MemoryLayout<Float>.stride)
        ncaMeans = trained?.means ?? device.makeBuffer(length: Self.ncaModelCount * 4 * MemoryLayout<Float>.stride)
        paint = (0..<2).compactMap { _ in texture(.rgba16Float) }
        ncaA = (0..<2).compactMap { _ in texture(.rgba16Float) }
        ncaB = (0..<2).compactMap { _ in texture(.rgba16Float) }
        ncaC = (0..<2).compactMap { _ in texture(.rgba16Float) }
        ncaLife = (0..<2).compactMap { _ in texture(.rgba16Float) }
        flow = (0..<2).compactMap { _ in texture(.rgba16Float) }
        albedo = texture(.rgba8Unorm)
        glow = texture(.rgba8Unorm)
        normalMap = texture(.rgba8Unorm)
        roughness = texture(.rgba8Unorm)

        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = albedo
        m.emission.contents = glow
        m.emission.intensity = Self.emission
        material = m
        m.normal.contents = normalMap
        m.roughness.contents = roughness
        m.metalness.contents = NSNumber(value: 0.0)
        m.clearCoat.contents = NSNumber(value: 0.3)
        m.clearCoatRoughness.contents = NSNumber(value: 0.15)
        m.transparencyMode = .aOne
        m.blendMode = .alpha
        m.writesToDepthBuffer = false
        plane.materials = [m]
        isAvailable = true
    }

    private static func loadNCAWeights(_ device: MTLDevice) -> (weights: MTLBuffer, means: MTLBuffer)? {
        let stride = MemoryLayout<Float>.stride
        let weightLength = ncaModelCount * ncaWeightCount * stride
        let meanLength = ncaModelCount * 4 * stride
        guard let url = Bundle.main.url(forResource: ncaWeightFile, withExtension: "bin"),
              let data = try? Data(contentsOf: url), data.count == weightLength + meanLength,
              let weights = data.withUnsafeBytes({ device.makeBuffer(bytes: $0.baseAddress!, length: weightLength) }),
              let means = data.withUnsafeBytes({ device.makeBuffer(bytes: $0.baseAddress! + weightLength, length: meanLength) })
        else { return nil }
        return (weights, means)
    }

    static let defaultResolution = 2048
    static let defaultWeaveThreadPitch: Float = 0.2 / 32

    // MARK: Painting

    func stamp(from a: SIMD2<Float>, to b: SIMD2<Float>, radius: Float, color paint: SIMD3<Float>,
               speed: Float, seed: Float, style: BrushStyle = .brush, drag moved: SIMD2<Float>? = nil,
               strokeSeed: Float? = nil, ncaModel: Int = 0) {
        guard stamps.count < Self.maxStamps else { return }
        let len = simd_length(moved ?? b - a)
        let moving = smoothStep(0.002, 0.02, len)
        let amount = style.amount ?? 0.03 + (0.3 - 0.03) * moving
        let dry = smoothStep(1.6, 4.5, speed) * style.bristles
        let drag = texelVelocity(moved ?? b - a)
        stamps.append(PaintStamp(segment: SIMD4(a.x, a.y, b.x, b.y),
                                 color: SIMD4(paint.x, paint.y, paint.z, 0),
                                 brush: SIMD4(radius, amount, dry, seed),
                                 motion: SIMD4(drag.x, drag.y, 0, style.push),
                                 shape: SIMD4(style.nibAngle, style.nibAspect, style.bristles, style.watery),
                                 extra: SIMD4(style.knife, style.impasto, style.runs, style.blend),
                                 nca: SIMD4(ncaLoaded ? style.nca : 0, style.ncaSeed, strokeSeed ?? seed, Float(ncaModel))))
        if ncaLoaded && style.nca > 0.5 { ncaUsed = true }
        settleTime = max(settleTime, 5 + style.watery * 3)
    }

    func erase(at center: SIMD2<Float>, radius: Float, dt: Float) {
        guard stamps.count < Self.maxStamps else { return }
        stamps.append(PaintStamp(segment: SIMD4(center.x, center.y, center.x, center.y),
                                 color: SIMD4(0, 0, 0, 1),
                                 brush: SIMD4(radius, 0, 0, 0),
                                 motion: SIMD4(0, 0, min(1, dt * 10), 0),
                                 shape: SIMD4(0, 1, 0, 0), extra: .zero, nca: .zero))
        settleTime = max(settleTime, 5)
    }

    func clear() {
        needsClear = true
        ncaUsed = false
        stamps.removeAll()
        undoQueue.removeAll()
        undoSteps.removeAll()
        undoFiles.removeAll()
    }

    // MARK: Undo

    // Remember the canvas as it is now; call it right before a stroke begins. False when the disk is still busy with the last copy, so this stroke joins the one before it.
    @discardableResult
    func saveUndoPoint() -> Bool {
        guard isAvailable, undoFiles.reserve() else { return false }
        let step = UndoStep(id: nextUndoID)
        nextUndoID += 1
        undoSteps.append(step)
        undoQueue.append(.save(step))
        return true
    }

    // Put the canvas back to the last remembered point. False when there is nothing to go back to.
    @discardableResult
    func undo() -> Bool {
        guard isAvailable, let step = undoSteps.popLast() else { return false }
        undoQueue.append(.restore(step, UndoLoad()))
        return true
    }

    private var undoTextureLength: Int { width * height * 8 }

    private func liveState() -> [MTLTexture]? {
        guard paint.count == 2, flow.count == 2, ncaA.count == 2, ncaB.count == 2, ncaC.count == 2, ncaLife.count == 2
        else { return nil }
        return [paint[current], flow[current], ncaA[ncaCurrent], ncaB[ncaCurrent], ncaC[ncaCurrent], ncaLife[ncaCurrent]]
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

    // A step that will never be restored: its files go once they are written.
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
        step.ncaUsed = ncaUsed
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
        ncaUsed = step.ncaUsed
        stamps.removeAll()
        settleTime = max(settleTime, 1)
        if step.blank {
            needsClear = true
            return
        }
        guard !load.failed, let staging = load.buffer else { return }
        let length = undoTextureLength
        for (index, texture) in live.enumerated() {
            blit.copy(from: staging, sourceOffset: index * length, sourceBytesPerRow: width * 8,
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

    // MARK: Per frame

    func update(dt: Float) {
        lastDT = dt
        simulate(dt: dt)
    }

    private func simulate(dt: Float) {
        guard needsClear || !stamps.isEmpty || settleTime > 0 || !undoQueue.isEmpty else { return }
        settleTime -= dt
        guard let commandQueue, let stepPipeline, let shadePipeline, paint.count == 2, flow.count == 2,
              let albedo, let glow, let normalMap, let roughness,
              let ncaPipeline, let ncaWeights, let ncaMeans, ncaA.count == 2, ncaB.count == 2, ncaC.count == 2, ncaLife.count == 2,
              let buffer = commandQueue.makeCommandBuffer() else { return }
        guard runUndoRequests(on: buffer) else {
            buffer.commit()
            return
        }
        guard let encoder = buffer.makeComputeCommandEncoder() else { return }

        var params = PaintParams(
            frame: SIMD4(topLeft.x, topLeft.y, worldPerTexel, dt),
            size: SIMD4(Float(width), Float(height), Float(stamps.count), needsClear ? 1 : 0),
            tune: SIMD4(Self.dryRate, Self.leveling, Self.damping, Self.gravity),
            shade: SIMD4(Self.normalStrength, Self.cavity, Self.reliefHeight, Self.bodyHeight),
            canvas: SIMD4(weaveThreadPitch / worldPerTexel, Self.weaveDepth, Self.grainHeight, overCamera ? 1 : 0),
            nca: SIMD4(Self.ncaStride, Self.ncaDT, Self.ncaFireRate, Float(frameNumber)),
            ncaShade: SIMD4(Self.ncaHeight, Self.ncaColor, Self.ncaLifePerSecond, Self.ncaJitter),
            ncaPatch: SIMD4(Self.ncaPatchSize, Self.ncaPatchEdge.x, Self.ncaPatchEdge.y, Self.ncaPatchBias),
            ncaSpeed: SIMD4(Self.ncaSlowSpeed, Self.ncaFastSpeed, 0, 0))
        frameNumber &+= 1
        let stampData = stamps.isEmpty
            ? [PaintStamp(segment: .zero, color: .zero, brush: .zero, motion: .zero, shape: .zero, extra: .zero, nca: .zero)]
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

        if needsClear || ncaUsed {
            let ncaNext = 1 - ncaCurrent
            encoder.setComputePipelineState(ncaPipeline)
            encoder.setTexture(ncaA[ncaCurrent], index: 0)
            encoder.setTexture(ncaB[ncaCurrent], index: 1)
            encoder.setTexture(ncaC[ncaCurrent], index: 2)
            encoder.setTexture(ncaLife[ncaCurrent], index: 3)
            encoder.setTexture(flow[current], index: 4)
            encoder.setTexture(ncaA[ncaNext], index: 5)
            encoder.setTexture(ncaB[ncaNext], index: 6)
            encoder.setTexture(ncaC[ncaNext], index: 7)
            encoder.setTexture(ncaLife[ncaNext], index: 8)
            encoder.setBytes(&params, length: MemoryLayout<PaintParams>.stride, index: 0)
            encoder.setBuffer(stampBuffer, offset: 0, index: 1)
            encoder.setBuffer(ncaWeights, offset: 0, index: 2)
            encoder.dispatchThreadgroups(groups, threadsPerThreadgroup: groupSize)
            ncaCurrent = ncaNext
        }

        encoder.setComputePipelineState(shadePipeline)
        encoder.setTexture(paint[next], index: 0)
        encoder.setTexture(flow[next], index: 1)
        encoder.setTexture(albedo, index: 2)
        encoder.setTexture(normalMap, index: 3)
        encoder.setTexture(roughness, index: 4)
        encoder.setTexture(ncaA[ncaCurrent], index: 5)
        encoder.setTexture(ncaLife[ncaCurrent], index: 6)
        encoder.setTexture(glow, index: 7)
        encoder.setBytes(&params, length: MemoryLayout<PaintParams>.stride, index: 0)
        encoder.setBuffer(ncaMeans, offset: 0, index: 1)
        encoder.dispatchThreadgroups(groups, threadsPerThreadgroup: groupSize)

        encoder.endEncoding()
        buffer.addCompletedHandler { @Sendable [gpuMeter] finished in
            gpuMeter.record(milliseconds: (finished.gpuEndTime - finished.gpuStartTime) * 1000)
        }
        buffer.commit()
        current = next
        stamps.removeAll(keepingCapacity: true)
        needsClear = false
    }
}
