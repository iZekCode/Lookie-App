//
//  GalleryOrderTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct GalleryOrderTests {
    private func painting(_ seconds: Double, deleted: Bool = false) -> Painting {
        Painting(paintedAt: Date(timeIntervalSince1970: seconds),
                 deletedAt: deleted ? Date(timeIntervalSince1970: seconds + 1) : nil)
    }

    @Test func newestComesFirst() {
        let old = painting(10), new = painting(30), mid = painting(20)
        #expect(GalleryOrder.shown([old, new, mid]).map(\.id) == [new.id, mid.id, old.id])
    }

    @Test func deletedPaintingsAreHidden() {
        let kept = painting(10), gone = painting(20, deleted: true)
        #expect(GalleryOrder.shown([gone, kept]).map(\.id) == [kept.id])
    }

    @Test func samePaintingTimeKeepsASteadyOrder() {
        let a = painting(10), b = painting(10)
        let first = GalleryOrder.shown([a, b]).map(\.id)
        #expect(GalleryOrder.shown([b, a]).map(\.id) == first)
    }

    @Test func nothingShownForNothing() {
        #expect(GalleryOrder.shown([]).isEmpty)
    }

    @Test func removingDropsOnlyThatPainting() {
        let a = painting(10), b = painting(20)
        #expect(GalleryOrder.removing(a.id, from: [a, b]).map(\.id) == [b.id])
        #expect(GalleryOrder.removing(UUID(), from: [a, b]).count == 2)
    }

    @Test func afterRemovingTheMiddleStandOnTheNextOne() {
        #expect(GalleryOrder.indexAfterRemoving(at: 1, countBefore: 4) == 1)
    }

    @Test func afterRemovingTheLastStepBack() {
        #expect(GalleryOrder.indexAfterRemoving(at: 3, countBefore: 4) == 2)
    }

    @Test func afterRemovingTheOnlyOneThereIsNowhereToStand() {
        #expect(GalleryOrder.indexAfterRemoving(at: 0, countBefore: 1) == nil)
    }

    @Test func steppingStopsAtBothEnds() {
        #expect(GalleryOrder.stepped(from: 0, by: -1, count: 3) == 0)
        #expect(GalleryOrder.stepped(from: 2, by: 1, count: 3) == 2)
        #expect(GalleryOrder.stepped(from: 1, by: 1, count: 3) == 2)
        #expect(GalleryOrder.stepped(from: 5, by: 0, count: 0) == 0)
    }
}
