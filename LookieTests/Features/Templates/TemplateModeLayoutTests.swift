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

    @Test(arguments: [Float(1.333), 1.43, 1.6, 1.78])
    func bothFramesStayInsideTheSidesAndBelowTheTitle(aspect: Float) {
        for frame in TemplateModeLayout.frames {
            let rect = rect(frame, aspect: aspect)
            #expect(rect.minX > 0.03 && rect.maxX < 0.97, "\(frame.id) \(aspect)")
            #expect(rect.minY >= 0.15, "\(frame.id) \(aspect)")
        }
    }

    @Test(arguments: [Float(1.333), 1.43])
    func onAnIPadTheFramesEndInsideTheScreen(aspect: Float) {
        for frame in TemplateModeLayout.frames {
            #expect(rect(frame, aspect: aspect).maxY <= 1, "\(frame.id) \(aspect)")
        }
    }

    @Test func theFramesAreAsTallAsTheOldWoodenSlices() {
        let mpp = FigmaWall.metresPerPoint
        let frames = TemplateModeLayout.frames
        #expect(abs(frames[0].size.y - 744 * mpp) < 0.01)
        #expect(abs(frames[1].size.y - 735 * mpp) < 0.01)
    }

    @Test func theFramesSitWhereTheOldSlicesDid() {
        let frames = TemplateModeLayout.frames
        #expect(abs(frames[0].center.x - FigmaWall.wallX(figma: 139 + 592 / 2)) < 0.001)
        #expect(abs(frames[0].center.y - FigmaWall.wallY(figma: 269 + 744 / 2)) < 0.001)
        #expect(abs(frames[1].center.x - FigmaWall.wallX(figma: 837 + 585 / 2)) < 0.001)
        #expect(abs(frames[1].center.y - FigmaWall.wallY(figma: 270 + 735 / 2)) < 0.001)
    }

    @Test func theFramesDoNotTouch() {
        let a = rect(TemplateModeLayout.frames[0], aspect: 1.6), b = rect(TemplateModeLayout.frames[1], aspect: 1.6)
        #expect(a.maxX < b.minX)
    }
}
