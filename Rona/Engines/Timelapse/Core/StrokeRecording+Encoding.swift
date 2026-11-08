//
//  StrokeRecording+Encoding.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// The file kept next to the painting: a version byte, then the squeezed events.
extension StrokeRecording {
    private enum Tag: UInt8 { case dab = 0, erase = 1 }
    private static let styleFields = 12
    private static let smallestRecord = 18

    func encoded() -> Data {
        let source = events.count > Self.maxEvents ? thinned(toAtMost: Self.maxEvents).events : events
        var out = ByteWriter()
        out.u32(UInt32(source.count))
        for event in source {
            switch event {
            case .dab(let d):
                out.u8(Tag.dab.rawValue)
                out.f64(d.t)
                out.vec(d.from)
                out.vec(d.to)
                out.f32(d.radius)
                out.f32(d.speed)
                out.f32(d.color.x); out.f32(d.color.y); out.f32(d.color.z)
                out.f32(d.seed)
                out.f32(d.strokeSeed)
                for value in Self.styleValues(d.style) { out.f32(value) }
                if let drag = d.drag {
                    out.u8(1)
                    out.vec(drag)
                } else {
                    out.u8(0)
                }
                out.u8(UInt8(truncatingIfNeeded: d.ncaModel))
                out.u8(UInt8(truncatingIfNeeded: d.brush.rawValue))
            case .erase(let e):
                out.u8(Tag.erase.rawValue)
                out.f64(e.t)
                out.vec(e.center)
                out.f32(e.radius)
                out.f32(e.dt)
            }
        }
        let packed = (try? (Data(out.bytes) as NSData).compressed(using: .zlib)) as Data?
        return Data([UInt8(Self.formatVersion)]) + (packed ?? Data())
    }

    // Nil for a wrong version, cut-off bytes or anything that does not read back cleanly.
    init?(data: Data) {
        guard let version = data.first, Int(version) == Self.formatVersion,
              let unpacked = try? (Data(data.dropFirst()) as NSData).decompressed(using: .zlib) else { return nil }
        var input = ByteReader(bytes: [UInt8](unpacked as Data))
        let count = Int(input.u32())
        guard !input.failed, count <= 2 * Self.maxEvents, count * Self.smallestRecord <= input.remaining else { return nil }
        var decoded: [RecordedEvent] = []
        decoded.reserveCapacity(count)
        for _ in 0..<count {
            guard let tag = Tag(rawValue: input.u8()) else { return nil }
            switch tag {
            case .dab:
                let t = input.f64()
                let from = input.vec()
                let to = input.vec()
                let radius = input.f32()
                let speed = input.f32()
                let color = SIMD3(input.f32(), input.f32(), input.f32())
                let seed = input.f32()
                let strokeSeed = input.f32()
                let style = Self.style((0..<Self.styleFields).map { _ in input.f32() })
                let drag: SIMD2<Float>? = input.u8() == 1 ? input.vec() : nil
                let ncaModel = Int(input.u8())
                guard let brush = CritterKind(rawValue: Int(input.u8())) else { return nil }
                decoded.append(.dab(RecordedDab(t: t, from: from, to: to, radius: radius, speed: speed, color: color,
                                                seed: seed, strokeSeed: strokeSeed, style: style, drag: drag,
                                                ncaModel: ncaModel, brush: brush)))
            case .erase:
                decoded.append(.erase(RecordedErase(t: input.f64(), center: input.vec(), radius: input.f32(),
                                                    dt: input.f32())))
            }
            if input.failed { return nil }
        }
        guard !input.failed, input.remaining == 0 else { return nil }
        self.init(events: decoded)
    }

    private static func styleValues(_ s: BrushStyle) -> [Float] {
        [s.amount ?? .nan, s.push, s.bristles, s.nibAngle, s.nibAspect, s.watery, s.knife, s.impasto, s.runs,
         s.blend, s.nca, s.ncaSeed]
    }

    private static func style(_ v: [Float]) -> BrushStyle {
        BrushStyle(amount: v[0].isNaN ? nil : v[0], push: v[1], bristles: v[2], nibAngle: v[3], nibAspect: v[4],
                   watery: v[5], knife: v[6], impasto: v[7], runs: v[8], blend: v[9], nca: v[10], ncaSeed: v[11])
    }
}
