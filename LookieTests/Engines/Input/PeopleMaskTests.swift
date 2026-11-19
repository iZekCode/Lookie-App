//
//  PeopleMaskTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import Testing
@testable import Lookie

struct PeopleMaskTests {
    private let mask = PeopleMask(width: 4, height: 2, labels: [1, 1, 0, 2,
                                                                1, 1, 0, 0])

    @Test func findsEachPersonsAreaAndMiddle() {
        let people = mask.people
        #expect(people.map(\.label) == [1, 2])
        #expect(people[0].area == 0.5)
        #expect(people[0].center == SIMD2(0.25, 0.5))
        #expect(people[1].center == SIMD2(0.875, 0.25))
    }

    @Test func coversAPointOnThePersonOrNextToIt() {
        #expect(mask.covers(1, near: SIMD2(0.1, 0.9), radius: 0))
        #expect(!mask.covers(1, near: SIMD2(0.6, 0.9), radius: 0))
        #expect(mask.covers(1, near: SIMD2(0.6, 0.9), radius: 1))
    }
}
