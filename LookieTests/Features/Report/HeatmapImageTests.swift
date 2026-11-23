//
//  HeatmapImageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import Lookie

struct HeatmapImageTests {
    private let count = SessionStats.heatmapColumns * SessionStats.heatmapRows

    @Test func nothingPaintedGivesNoPicture() {
        #expect(HeatmapImage.rgba(cells: Array(repeating: 0, count: count), tint: nil) == nil)
        #expect(HeatmapImage.make(cells: Array(repeating: 0, count: count), tint: nil) == nil)
    }

    @Test func smoothPictureIsTheTinyOneMadeBiggerAndNothingPaintedGivesNone() throws {
        var cells = Array(repeating: 0.0, count: count)
        cells[40] = 3
        let image = try #require(HeatmapImage.smooth(cells: cells, tint: nil, scale: 4))
        #expect(image.width == SessionStats.heatmapColumns * 4)
        #expect(image.height == SessionStats.heatmapRows * 4)
        #expect(HeatmapImage.smooth(cells: Array(repeating: 0, count: count), tint: nil, scale: 4) == nil)
    }

    @Test func wrongSizeGivesNoPicture() {
        #expect(HeatmapImage.rgba(cells: [1, 2, 3], tint: nil) == nil)
    }

    @Test func emptyCellsStayClearAndTheBusiestIsStrongest() throws {
        var cells = Array(repeating: 0.0, count: count)
        cells[0] = 4
        cells[1] = 1
        let pixels = try #require(HeatmapImage.rgba(cells: cells, tint: nil))
        #expect(pixels.count == count * 4)
        #expect(pixels[3] == 255)
        #expect(pixels[7] > 0 && pixels[7] < pixels[3])
        #expect(pixels[11] == 0)
    }

    @Test func bothHandsGlowGreenTheLeftHandBlueAndTheRightHandOrange() throws {
        var cells = Array(repeating: 0.0, count: count)
        cells[0] = 1
        let both = try #require(HeatmapImage.rgba(cells: cells, tint: nil))
        let left = try #require(HeatmapImage.rgba(cells: cells, tint: .left))
        let right = try #require(HeatmapImage.rgba(cells: cells, tint: .right))
        #expect(both[1] > both[0] && both[1] > both[2])
        #expect(left[2] > left[1] && left[1] > left[0])
        #expect(right[0] > right[1] && right[1] > right[2])
    }

    @Test func buildsAPictureOneCellPerPixel() throws {
        var cells = Array(repeating: 0.0, count: count)
        cells[10] = 2
        let image = try #require(HeatmapImage.make(cells: cells, tint: .left))
        #expect(image.width == SessionStats.heatmapColumns)
        #expect(image.height == SessionStats.heatmapRows)
    }
}
