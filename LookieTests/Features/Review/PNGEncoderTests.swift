//
//  PNGEncoderTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Lookie

struct PNGEncoderTests {
    @Test func theBytesDecodeBackToThePicture() throws {
        let image = try #require(ReviewDraft.sample().photos.paint)
        let data = try #require(PNGEncoder.data(from: image))

        #expect(Array(data.prefix(4)) == [0x89, 0x50, 0x4E, 0x47])
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(decoded.width == image.width && decoded.height == image.height)
    }
}
