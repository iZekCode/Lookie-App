//
//  HallDetailTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct HallDetailTests {
    @Test func theOneInFrontAndItsNeighboursAreFullSize() {
        #expect(HallDetail.wanted(index: 5, focused: 5) == .full)
        #expect(HallDetail.wanted(index: 4, focused: 5) == .full)
        #expect(HallDetail.wanted(index: 6, focused: 5) == .full)
    }

    @Test func nearbyOnesGetASmallPicture() {
        #expect(HallDetail.wanted(index: 7, focused: 5) == .thumbnail)
        #expect(HallDetail.wanted(index: 1, focused: 5) == .thumbnail)
        #expect(HallDetail.wanted(index: 9, focused: 5) == .thumbnail)
    }

    @Test func farOnesStayBlank() {
        #expect(HallDetail.wanted(index: 10, focused: 5) == .none)
        #expect(HallDetail.wanted(index: 0, focused: 5) == .none)
    }

    @Test func fullIsSharperThanThumbnailIsSharperThanNone() {
        #expect(HallDetail.none < .thumbnail)
        #expect(HallDetail.thumbnail < .full)
    }
}
