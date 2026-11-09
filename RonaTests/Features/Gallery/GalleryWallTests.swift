//
//  GalleryWallTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import CoreGraphics
import Testing
@testable import Rona

struct GalleryWallTests {
    @Test func spotsMatchTheSlideSizes() {
        #expect(GalleryWall.first.count == GallerySlides.firstCapacity)
        #expect(GalleryWall.later.count == GallerySlides.laterCapacity)
    }

    @Test func everySlideAfterTheFirstUsesTheSameSpots() {
        #expect(GalleryWall.slots(onSlide: 0) == GalleryWall.first)
        #expect(GalleryWall.slots(onSlide: 1) == GalleryWall.later)
        #expect(GalleryWall.slots(onSlide: 7) == GalleryWall.later)
    }

    @Test func everyFrameStaysOnTheWall() {
        for slot in GalleryWall.first + GalleryWall.later {
            let height = slot.width * GalleryWall.frameAspect
            let box = CGRect(x: slot.center.x - slot.width / 2, y: slot.center.y - height / 2, width: slot.width, height: height)
            #expect(CGRect(origin: .zero, size: GalleryWall.size).contains(box), "\(slot)")
        }
    }

    @Test func framesOnOneSlideDoNotTouch() {
        for slots in [GalleryWall.first, GalleryWall.later] {
            for (a, b) in slots.indices.flatMap({ i in slots.indices.filter { $0 > i }.map { (i, $0) } }) {
                let boxA = box(slots[a]), boxB = box(slots[b])
                #expect(!boxA.intersects(boxB), "\(a) and \(b)")
            }
        }
    }

    private func box(_ slot: GalleryFrameSlot) -> CGRect {
        let height = slot.width * GalleryWall.frameAspect
        return CGRect(x: slot.center.x - slot.width / 2, y: slot.center.y - height / 2, width: slot.width, height: height)
    }
}
