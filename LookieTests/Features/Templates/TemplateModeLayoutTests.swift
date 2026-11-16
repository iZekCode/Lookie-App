//
//  TemplateModeLayoutTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct TemplateModeLayoutTests {
    private func rect(_ frame: WallFrame, aspect: Float) -> CGRect {
        GalleryRoomLayout.screenRect(center: [frame.center.x, frame.center.y], size: frame.size, cameraX: 0, aspect: aspect)
    }

    @Test func twoPortraitFramesBelongToTheModes() {
        let frames = TemplateModeLayout.frames
        #expect(frames.map(\.id) == ["free", "template"])
        #expect(frames.allSatisfy { $0.shape == .portrait })
        #expect(frames[0].center.x < 0 && frames[1].center.x > 0)
    }

    @Test(arguments: [Float(1.333), 1.6, 1.78])
    func bothFramesStayWholeOnScreenBelowTheTitle(aspect: Float) {
        for frame in TemplateModeLayout.frames {
            let rect = rect(frame, aspect: aspect)
            #expect(rect.minX > 0.05 && rect.maxX < 0.95, "\(frame.id) \(aspect)")
            #expect(rect.minY >= 0.15 && rect.maxY < 0.9, "\(frame.id) \(aspect)")
        }
    }

    @Test func theFramesDoNotTouch() {
        let a = rect(TemplateModeLayout.frames[0], aspect: 1.6), b = rect(TemplateModeLayout.frames[1], aspect: 1.6)
        #expect(a.maxX < b.minX)
    }
}
