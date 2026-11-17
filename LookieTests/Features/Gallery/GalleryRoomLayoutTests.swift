//
//  GalleryRoomLayoutTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct GalleryRoomLayoutTests {
    @Test func theAnchorsMatchTheSlideCapacities() {
        #expect(GalleryRoomLayout.firstAnchors.count == GallerySlides.firstCapacity)
        #expect(GalleryRoomLayout.laterAnchors.count == GallerySlides.laterCapacity)
    }

    @Test func theFirstTwoFramesHangInTheFirstRoomWhereTheDesignersFramesAre() {
        let points = (0..<2).map { GalleryRoomLayout.hangPoint(place: $0) }
        #expect(points.map(\.x) == [4.0214, 5.2074])
        #expect(points.map(\.y) == [2.8581, 1.1384])
    }

    @Test func laterFramesHangInTheNextRoomsOneRoomWidthApart() {
        #expect(abs(GalleryRoomLayout.hangPoint(place: 2).x - (7.2 + 2.4689)) < 0.0001)
        #expect(abs(GalleryRoomLayout.hangPoint(place: 5).x - (7.2 + 4.7348)) < 0.0001)
        #expect(abs(GalleryRoomLayout.hangPoint(place: 6).x - (14.4 + 2.4689)) < 0.0001)
    }

    @Test func aPlaceIsAnswerableAsARoomAndASlot() {
        #expect(GalleryRoomLayout.roomSlot(place: 0) == (0, 0))
        #expect(GalleryRoomLayout.roomSlot(place: 1) == (0, 1))
        #expect(GalleryRoomLayout.roomSlot(place: 2) == (1, 0))
        #expect(GalleryRoomLayout.roomSlot(place: 5) == (1, 3))
        #expect(GalleryRoomLayout.roomSlot(place: 6) == (2, 0))
        #expect(GalleryRoomLayout.roomSlot(place: -4) == (0, 0))
    }

    @Test func everyFrameHangsOnTheWallInItsOwnRoom() {
        let slides = GallerySlides(paintingCount: 40)
        let half = GalleryRoomLayout.frameSize * GalleryRoomLayout.galleryScale / 2
        for place in 0..<40 {
            let point = GalleryRoomLayout.hangPoint(place: place)
            let room = slides.slide(containing: place)
            #expect(point.x > GalleryRoomLayout.roomX(room), "\(place)")
            #expect(point.x < GalleryRoomLayout.roomX(room + 1), "\(place)")
            #expect(point.y > half.y)
            #expect(point.y + half.y < GalleryRoomLayout.wallHeight)
            #expect(point.z == 0)
        }
    }

    @Test func framesInOneRoomNeverOverlap() {
        let slides = GallerySlides(paintingCount: 40)
        let size = GalleryRoomLayout.frameSize * GalleryRoomLayout.galleryScale
        for a in 0..<40 {
            for b in (a + 1)..<40 where slides.slide(containing: a) == slides.slide(containing: b) {
                let pa = GalleryRoomLayout.hangPoint(place: a), pb = GalleryRoomLayout.hangPoint(place: b)
                #expect(abs(pa.x - pb.x) >= size.x || abs(pa.y - pb.y) >= size.y, "\(a) \(b)")
            }
        }
    }

    @Test func framesInTheFirstRoomStayClearOfTheWindowAndAquarium() {
        for place in 0..<2 {
            #expect(GalleryRoomLayout.hangPoint(place: place).x - GalleryRoomLayout.frameSize.x * GalleryRoomLayout.galleryScale / 2 >= 2.5)
        }
    }

    @Test func everyFrameIsWhollyOnScreenOnAnyIPadShape() {
        let slides = GallerySlides(paintingCount: 40)
        for aspect: Float in [1.33, 1.43] {
            for place in 0..<40 {
                let rect = GalleryRoomLayout.screenFrame(place: place, cameraX: GalleryRoomLayout.cameraX(room: slides.slide(containing: place)),
                                                         aspect: aspect)
                #expect(rect.minX > 0 && rect.maxX < 1 && rect.minY > 0 && rect.maxY < 0.8, "\(place) \(aspect)")
            }
        }
    }

    @Test func theCameraStandsInTheMiddleOfItsRoom() {
        #expect(abs(GalleryRoomLayout.cameraX(room: 1) - 10.8) < 0.0001)
        #expect(abs(GalleryRoomLayout.cameraX(room: 2) - 18.0) < 0.0001)
    }

    @Test func theCameraStandsALittleLeftOfTheMiddleInTheFirstRoom() {
        #expect(GalleryRoomLayout.cameraX(room: 0) == 3.25)
        #expect(GalleryRoomLayout.cameraX(room: -1) == 3.25)
    }

    @Test func thePaperIsSixteenByTen() {
        let paper = GalleryRoomLayout.paperSize
        #expect(abs(paper.x / paper.y - 1.6) < 0.001)
        let edge = (GalleryRoomLayout.frameSize.x - paper.x) / 2
        #expect(abs(edge - GalleryRoomLayout.frameEdge * GalleryRoomLayout.frameScale) < 0.0001)
    }

    @Test func aFrameInTheMiddleOfTheViewIsCentredLeftToRight() {
        let rect = GalleryRoomLayout.screenFrame(place: 0, cameraX: GalleryRoomLayout.hangPoint(place: 0).x, aspect: 1.5)
        #expect(abs(rect.midX - 0.5) < 0.0001)
        #expect(rect.width > 0 && rect.height > 0)
    }

    @Test func aFrameRightOfTheCameraShowsRightOfTheMiddle() {
        #expect(GalleryRoomLayout.screenFrame(place: 1, cameraX: 3.6, aspect: 1.5).midX > 0.5)
    }

    @Test func aWiderScreenKeepsTheFrameWidthAndMakesItTaller() {
        let tall = GalleryRoomLayout.screenFrame(place: 1, cameraX: 3.6, aspect: 1.33)
        let wide = GalleryRoomLayout.screenFrame(place: 1, cameraX: 3.6, aspect: 1.78)
        #expect(abs(tall.width - wide.width) < 0.0001)
        #expect(wide.height > tall.height)
    }

    @Test func theNextRoomsFirstFrameDoesNotPeekIntoTheView() {
        let rect = GalleryRoomLayout.screenFrame(place: 2, cameraX: 3.6, aspect: 1.5)
        #expect(rect.minX >= 1)
    }

    @Test func theDesignersFrameIsOneThousandthsOfAMetreAsTheHandoffSays() {
        let paper = GalleryRoomLayout.paperSize * GalleryRoomLayout.galleryScale
        #expect(abs(paper.x - 2.1099) < 0.001)
        #expect(abs(paper.y - 1.3187) < 0.001)
    }

    @Test func theTopOfTheViewStaysOnTheWallOnAnyIPadShape() {
        for aspect: Float in [1.33, 1.43, 1.78] {
            let halfTall = GalleryRoomLayout.cameraDistance * Float(tan(GalleryRoomLayout.horizontalFOV * .pi / 360)) / aspect
            #expect(GalleryRoomLayout.cameraHeight(aspect: aspect) + halfTall <= GalleryRoomLayout.wallHeight, "\(aspect)")
        }
    }

    @Test func theCameraKeepsItsHeightOnAnyIPadShape() {
        for aspect: Float in [1.33, 1.43, 1.78] {
            #expect(GalleryRoomLayout.cameraHeight(aspect: aspect) == GalleryRoomLayout.cameraHeight, "\(aspect)")
        }
    }

    @Test func aRectAtTheCameraIsCentredLeftToRight() {
        let rect = GalleryRoomLayout.screenRect(center: [10, 2], size: [1, 1], cameraX: 10, aspect: 1.6)
        #expect(abs(rect.midX - 0.5) < 0.0001)
    }

    @Test func aRectAtTheCameraHeightIsCentredTopToBottom() {
        let rect = GalleryRoomLayout.screenRect(center: [10, GalleryRoomLayout.cameraHeight(aspect: 1.6)], size: [1, 1], cameraX: 10, aspect: 1.6)
        #expect(abs(rect.midY - 0.5) < 0.0001)
    }

    @Test func screenFrameIsTheRectOfItsHangPoint() {
        for place in 0..<9 {
            let point = GalleryRoomLayout.hangPoint(place: place)
            let expected = GalleryRoomLayout.screenRect(center: [point.x, point.y], size: GalleryRoomLayout.frameSize * GalleryRoomLayout.galleryScale,
                                                        cameraX: 3.6, aspect: 1.6)
            #expect(GalleryRoomLayout.screenFrame(place: place, cameraX: 3.6, aspect: 1.6) == expected, "\(place)")
        }
    }

    @Test func aNearerDepthMakesTheRectBigger() {
        let far = GalleryRoomLayout.screenRect(center: [3.6, 2], size: [1, 1], cameraX: 3.6, aspect: 1.6)
        let near = GalleryRoomLayout.screenRect(center: [3.6, 2], size: [1, 1], cameraX: 3.6, aspect: 1.6, depth: 3)
        #expect(near.width > far.width)
    }

    @Test func aSmallWallFrameIsShallowerInTheSameRatioAsItsSize() {
        #expect(GalleryRoomLayout.wallDepthShare(scale: GalleryRoomLayout.referenceWallScale) == 1)
        #expect(GalleryRoomLayout.wallDepthShare(scale: GalleryRoomLayout.referenceWallScale / 2) == 0.5)
        #expect(GalleryRoomLayout.wallDepthShare(scale: GalleryRoomLayout.referenceWallScale * 2) == 1)
        #expect(GalleryRoomLayout.wallDepthShare(scale: 0) == 0)
    }
}
