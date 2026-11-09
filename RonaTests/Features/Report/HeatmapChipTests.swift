//
//  HeatmapChipTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation
import Testing
@testable import Rona

struct HeatmapChipTests {
    private func session(_ seconds: Double) -> PaintingSession {
        PaintingSession(painting: Painting(paintedAt: Date(timeIntervalSince1970: seconds)), stats: SessionStats())
    }

    @Test func oneOrNoPaintingNeedsNoChoice() {
        #expect(HeatmapChip.chips(for: []).isEmpty)
        #expect(HeatmapChip.chips(for: [session(10)]).isEmpty)
    }

    @Test func paintingsAreNumberedFromTheFirstOneMade() {
        let morning = session(10), noon = session(20), evening = session(30)
        let chips = HeatmapChip.chips(for: [evening, noon, morning])

        #expect(chips.map(\.id) == [morning.id, noon.id, evening.id])
        #expect(chips.map(\.number) == [1, 2, 3])
        #expect(chips.map(\.paintedAt) == [morning, noon, evening].map(\.painting.paintedAt))
    }
}
