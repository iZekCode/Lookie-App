//
//  CameraTimelapse.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// The child at the easel as small camera snapshots, kept in one file next to the painting on this iPad and never sent anywhere.
nonisolated struct CameraTimelapse: Equatable, Sendable {
    // OFF on purpose: this records a child's face and body. Turn it on only after the privacy review and the consent text cover it (see "I1 result" in docs/handover.md).
    static let isEnabled = false

    static let formatVersion: UInt32 = 1
    static let framesPerSecond: Double = 10
    private static let magic: [UInt8] = Array("RNCT".utf8)

    var frames: [Data] = []

    var isEmpty: Bool { frames.isEmpty }

    init(frames: [Data] = []) { self.frames = frames }

    // The file: "RNCT", the version, the frame count, then each frame as its length and its bytes.
    func encoded() -> Data {
        var data = Data(Self.magic)
        func put(_ value: UInt32) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        put(Self.formatVersion)
        put(UInt32(frames.count))
        for frame in frames {
            put(UInt32(frame.count))
            data.append(frame)
        }
        return data
    }

    // Nil when the bytes are not a camera timelapse, or one from a newer format.
    init?(data: Data) {
        let bytes = [UInt8](data)
        var at = 0
        func take(_ n: Int) -> ArraySlice<UInt8>? {
            guard n >= 0, at + n <= bytes.count else { return nil }
            defer { at += n }
            return bytes[at..<(at + n)]
        }
        func number() -> UInt32? {
            guard let slice = take(4) else { return nil }
            return slice.reversed().reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        }
        guard let magic = take(4), Array(magic) == Self.magic,
              let version = number(), version == Self.formatVersion,
              let count = number() else { return nil }
        var frames: [Data] = []
        for _ in 0..<count {
            guard let length = number(), let frame = take(Int(length)) else { return nil }
            frames.append(Data(frame))
        }
        self.frames = frames
    }
}
