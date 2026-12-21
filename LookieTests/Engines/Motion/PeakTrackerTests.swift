//
//  PeakTrackerTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct PeakTrackerTests {
    @Test func needsThreeReadingsBeforeItCounts() {
        var tracker = PeakTracker()
        #expect(tracker.add(50, at: 0, key: .left) == nil)
        #expect(tracker.add(50, at: 0.05, key: .left) == nil)
        #expect(tracker.add(50, at: 0.1, key: .left) == 50)
        #expect(tracker.peaks[.left] == 50)
    }

    @Test func oneWildReadingDoesNotMakeARecord() {
        var tracker = PeakTracker()
        for (i, value) in [40.0, 40, 170, 40, 40].enumerated() { tracker.add(value, at: Double(i) * 0.05, key: .right) }
        #expect(tracker.peaks[.right] == 40)
    }

    @Test func sidesAreKeptApart() {
        var tracker = PeakTracker()
        for i in 0..<4 { tracker.add(30, at: Double(i) * 0.05, key: .left) }
        #expect(tracker.peaks[.right] == nil)
    }

    @Test func oldReadingsLeaveTheWindow() {
        var tracker = PeakTracker()
        for i in 0..<3 { tracker.add(100, at: Double(i) * 0.05, key: .left) }
        for i in 0..<3 { tracker.add(20, at: 5 + Double(i) * 0.05, key: .left) }
        #expect(tracker.peaks[.left] == 100)
        #expect(tracker.add(20, at: 5.2, key: .left) == 20)
    }

    @Test func onlyTheRecordsComeBackFromDisk() throws {
        var tracker = PeakTracker()
        for k in 0..<3 { tracker.add(120, at: 1000 + Double(k) * 0.05, key: .left) }
        var again = try PropertyListDecoder().decode(PeakTracker.self, from: PropertyListEncoder().encode(tracker))
        #expect(again.peaks == [.left: 120])
        let median = again.add(90, at: 2, key: .left)
        #expect(median == nil)
        #expect(again.peaks == [.left: 120])
    }
}
