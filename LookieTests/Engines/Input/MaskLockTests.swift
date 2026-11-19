//
//  MaskLockTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import Testing
@testable import Lookie

struct MaskLockTests {
    // A 10 by 10 mask with one rectangle per person: label, first and last column, first and last row.
    private func mask(_ people: [(UInt8, ClosedRange<Int>, ClosedRange<Int>)]) -> PeopleMask {
        var labels = [UInt8](repeating: 0, count: 100)
        for (label, columns, rows) in people {
            for y in rows { for x in columns { labels[y * 10 + x] = label } }
        }
        return PeopleMask(width: 10, height: 10, labels: labels)
    }

    @Test func locksOntoTheOneBigPersonInTheMiddle() {
        var lock = MaskLock()
        let child = lock.update(mask([(1, 3...6, 2...9), (2, 0...0, 0...2)]), at: 0)
        #expect(child == 1)
        #expect(lock.isLocked)
    }

    @Test func waitsWhenTwoBigPeopleStandInTheMiddle() {
        var lock = MaskLock()
        let child = lock.update(mask([(1, 2...4, 2...9), (2, 5...7, 2...9)]), at: 0)
        #expect(child == nil)
        #expect(!lock.isLocked)
    }

    @Test func followsTheChildEvenWhenItsLabelChanges() {
        var lock = MaskLock()
        _ = lock.update(mask([(1, 3...6, 2...9)]), at: 0)
        let child = lock.update(mask([(1, 0...1, 0...9), (3, 4...7, 2...9)]), at: 0.1)
        #expect(child == 3)
    }

    @Test func holdsTheLockForAMomentThenLocksAgain() {
        var lock = MaskLock()
        _ = lock.update(mask([(1, 3...6, 2...9)]), at: 0)
        #expect(lock.update(mask([]), at: 0.3) == nil)
        #expect(lock.isLocked)
        _ = lock.update(mask([]), at: 1)
        #expect(!lock.isLocked)
    }
}
