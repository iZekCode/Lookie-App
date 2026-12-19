//
//  PaintPackerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation
import Testing
@testable import Lookie

struct PaintPackerTests {
    private let bytes = (0..<40_000).map { UInt8(($0 / 7) % 251) }

    private func unpack(_ packed: Data, size: Int) -> [UInt8]? {
        var out = [UInt8](repeating: 0, count: size)
        return out.withUnsafeMutableBytes { PaintPacker.unpack(packed, into: $0) } ? out : nil
    }

    @Test func thePictureComesBackExactly() throws {
        let packed = try #require(bytes.withUnsafeBytes { PaintPacker.pack($0) })
        #expect(packed.count < bytes.count)
        #expect(unpack(packed, size: bytes.count) == bytes)
    }

    @Test func aDamagedPictureIsRefused() throws {
        let packed = try #require(bytes.withUnsafeBytes { PaintPacker.pack($0) })
        #expect(unpack(packed.prefix(packed.count / 2), size: bytes.count) == nil)
        #expect(unpack(Data(), size: bytes.count) == nil)
        #expect(unpack(packed, size: bytes.count + 1) == nil)
    }
}
