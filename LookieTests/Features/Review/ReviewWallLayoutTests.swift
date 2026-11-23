//
//  ReviewWallLayoutTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct ReviewWallLayoutTests {
    @Test(arguments: [Float(1.333), 1.439, 1.451])
    func theFrameIsWholeOnScreenBelowTheTitle(aspect: Float) {
        let frame = ReviewWallLayout.frame
        let rect = GalleryRoomLayout.screenRect(center: [frame.center.x, frame.center.y], size: frame.size, cameraX: 0, aspect: aspect)
        #expect(rect.minX > 0.03 && rect.maxX < 0.97, "\(aspect)")
        #expect(rect.minY >= 0.15 && rect.maxY <= 1, "\(aspect)")
    }

    @Test func thePaperIsInsideTheFrame() {
        let frame = ReviewWallLayout.frame
        let paper = GalleryRoomLayout.paperSize * frame.scale
        #expect(paper.x < frame.size.x && paper.y < frame.size.y)
        #expect(abs(paper.x / paper.y - 1.6) < 0.001)
    }

    @Test func theFrameIsCentredLeftToRight() {
        #expect(ReviewWallLayout.frame.center.x == 0)
    }
}
