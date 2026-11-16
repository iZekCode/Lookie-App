//
//  TemplateMakerLayoutTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct TemplateMakerLayoutTests {
    private func rect(_ frame: WallFrame, aspect: Float) -> CGRect {
        GalleryRoomLayout.screenRect(center: [frame.center.x, frame.center.y], size: frame.size, cameraX: 0, aspect: aspect)
    }

    @Test func threeTallFramesOfferPhotoCameraAndIdea() {
        let frames = TemplateMakerLayout.sources
        #expect(frames.map(\.id) == ["photo", "camera", "idea"])
        #expect(frames.allSatisfy { $0.shape == .portrait })
        #expect(frames[0].center.x < frames[1].center.x && frames[1].center.x < frames[2].center.x)
    }

    @Test(arguments: [Float(1.333), 1.6, 1.78])
    func everyFrameStaysWholeOnScreenBelowTheTitle(aspect: Float) {
        for frame in TemplateMakerLayout.sources + [TemplateMakerLayout.centered, TemplateMakerLayout.beside] {
            let rect = rect(frame, aspect: aspect)
            #expect(rect.minX > 0.03 && rect.maxX < 0.97, "\(frame.id) \(aspect)")
            #expect(rect.minY >= 0.15 && rect.maxY < 0.8, "\(frame.id) \(aspect)")
        }
    }

    @Test func theSourceFramesDoNotTouch() {
        let rects = TemplateMakerLayout.sources.map { rect($0, aspect: 1.6) }
        #expect(rects[0].maxX < rects[1].minX)
        #expect(rects[1].maxX < rects[2].minX)
    }

    @Test func theBesideFrameLeavesTheRightThirdFree() {
        #expect(rect(TemplateMakerLayout.beside, aspect: 1.6).maxX <= 0.62)
    }
}
