//
//  PDFPictureGridTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct PDFPictureGridTests {
    private let room = CGSize(width: 515, height: 240)

    @Test func onePictureTakesTheWholeRoom() {
        let layout = PDFPictureGrid.layout(count: 1, in: room)
        #expect(layout.columns == 1)
        #expect(layout.rows == 1)
        #expect(layout.cell == room)
    }

    @Test func twoPicturesSitSideBySide() {
        let layout = PDFPictureGrid.layout(count: 2, in: room)
        #expect(layout.columns == 2)
        #expect(layout.rows == 1)
    }

    @Test func fourPicturesMakeTwoByTwo() {
        let layout = PDFPictureGrid.layout(count: 4, in: room)
        #expect(layout.columns == 2)
        #expect(layout.rows == 2)
    }

    @Test func theMorePicturesTheSmallerEachOne() {
        var previous = CGFloat.greatestFiniteMagnitude
        for count in 1...20 {
            let cell = PDFPictureGrid.layout(count: count, in: room).cell
            let fitted = min(cell.width, cell.height * 4 / 3)
            #expect(fitted <= previous + 0.001)
            previous = fitted
        }
    }

    @Test func everyPictureFitsInsideTheRoom() {
        for count in 1...30 {
            let layout = PDFPictureGrid.layout(count: count, in: room)
            #expect(layout.rows * layout.columns >= count)
            #expect(CGFloat(layout.columns) * layout.cell.width + CGFloat(layout.columns - 1) * 8 <= room.width + 0.001)
            #expect(CGFloat(layout.rows) * layout.cell.height + CGFloat(layout.rows - 1) * 8 <= room.height + 0.001)
        }
    }

    @Test func noPictureOrNoRoomGivesAnEmptyCell() {
        #expect(PDFPictureGrid.layout(count: 0, in: room).cell == .zero)
        #expect(PDFPictureGrid.layout(count: 3, in: .zero).cell == .zero)
    }
}
