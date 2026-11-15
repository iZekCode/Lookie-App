//
//  BuddyModeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct BuddyModeTests {
    @Test func noHandMeansIdle() {
        #expect(BuddyMode.mode(for: nil) == .idle)
    }

    @Test func openHandRoamsAndFistPaints() {
        #expect(BuddyMode.mode(for: .open) == .roam)
        #expect(BuddyMode.mode(for: .fist) == .paint)
    }
}
