//
//  TemplateWallLayoutTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import CoreGraphics
import Testing
@testable import Lookie

struct TemplateWallLayoutTests {
    private let mpp = FigmaWall.metresPerPoint

    private func layout(_ count: Int, made: Int = 0, create: Bool = true) -> TemplateWallLayout {
        TemplateWallLayout(madeCount: made, designCount: count, hasCreate: create)
    }

    private func top(_ frame: WallFrame) -> Float { frame.center.y + frame.size.y / 2 }

    private func rect(_ frame: WallFrame) -> CGRect {
        CGRect(x: Double(frame.center.x - frame.size.x / 2), y: Double(frame.center.y - frame.size.y / 2),
               width: Double(frame.size.x), height: Double(frame.size.y))
    }

    @Test func theGridUsesThreeColumns() {
        let xs = Set(layout(38).cells.filter { $0.kind != .hero }.map(\.frame.center.x))
        #expect(xs.count == 3)
    }

    @Test func createIsTheFirstGridCellWhenOffered() {
        let cells = layout(5).cells
        #expect(cells[0].kind == .hero)
        #expect(cells[1].kind == .create)
        #expect(cells[2].kind == .design(0))
        #expect(cells.count == 7)
    }

    @Test func noCreateCellWhenNotOffered() {
        let cells = layout(5, create: false).cells
        #expect(!cells.contains { $0.kind == .create })
        #expect(cells[1].kind == .design(0))
        #expect(cells.count == 6)
    }

    @Test func frameIDsAreStable() {
        let cells = layout(2).cells
        #expect(cells.map(\.frame.id) == ["hero", "create", "design-0", "design-1"])
    }

    @Test(arguments: [0, 1, 2, 38, 120])
    func noTwoFramesOverlap(count: Int) {
        let frames = layout(count).cells.map(\.frame)
        for a in frames.indices {
            for b in frames.indices where b > a {
                #expect(!rect(frames[a]).intersects(rect(frames[b])), "\(frames[a].id) \(frames[b].id)")
            }
        }
    }

    @Test(arguments: [0, 1, 38, 120])
    func everyFrameStaysInsideTheWall(count: Int) {
        for cell in layout(count).cells {
            #expect(abs(cell.frame.center.x) + cell.frame.size.x / 2 <= 3.4, "\(cell.frame.id)")
        }
    }

    @Test func contentHeightGrowsWithTheCount() {
        #expect(layout(38).contentHeight > layout(3).contentHeight)
        #expect(layout(120).contentHeight > layout(38).contentHeight)
    }

    @Test(arguments: [0, 1, 2])
    func theScrollLimitIsNeverNegative(count: Int) {
        #expect(layout(count).scrollLimit(visibleHeight: 5.4) >= 0)
        #expect(layout(count).scrollLimit(visibleHeight: 100) == 0)
    }

    @Test func theHeroIsAboveTheMadeTitleAboveTheMadeGridAboveTheBuiltInTitleAboveTheBuiltInGrid() throws {
        let layout = layout(10, made: 4)
        let hero = layout.cells[0].frame
        let made = layout.cells.filter { if case .create = $0.kind { true } else if case .made = $0.kind { true } else { false } }
        let builtIn = layout.cells.filter { if case .design = $0.kind { true } else { false } }
        let madeLabelY = try #require(layout.madeLabelY)
        #expect(hero.center.y - hero.size.y / 2 > layout.heroLabelY)
        #expect(layout.heroLabelY > madeLabelY)
        #expect(madeLabelY > (made.map { top($0.frame) }.max() ?? 0))
        #expect((made.map { $0.frame.center.y - $0.frame.size.y / 2 }.min() ?? 0) > layout.gridLabelY)
        #expect(layout.gridLabelY > (builtIn.map { top($0.frame) }.max() ?? 0))
    }

    @Test func madeTemplatesHangAfterCreateInTheirOwnSection() {
        let cells = layout(3, made: 2).cells
        #expect(cells.map(\.frame.id) == ["hero", "create", "made-0", "made-1", "design-0", "design-1", "design-2"])
    }

    @Test func theMadeSectionShowsOnlyCreateWhenNothingIsMade() throws {
        let layout = layout(3)
        #expect(layout.madeLabelY != nil)
        #expect(layout.cells.filter { $0.kind == .create }.count == 1)
    }

    @Test func noMadeSectionWithoutCreateOrMadeTemplates() {
        #expect(layout(3, create: false).madeLabelY == nil)
        #expect(layout(3, made: 1, create: false).madeLabelY != nil)
    }

    @Test func theBuiltInGridStartsOnItsOwnRowBelowTheMadeOnes() {
        let cells = layout(3, made: 3).cells
        let lastMade = cells.first { $0.frame.id == "made-2" }!.frame
        let firstBuiltIn = cells.first { $0.frame.id == "design-0" }!.frame
        #expect(top(firstBuiltIn) < lastMade.center.y - lastMade.size.y / 2)
    }

    @Test func theHeroIsAThousandFigmaPointsWide() {
        let hero = layout(3).cells[0].frame
        #expect(abs(hero.size.x - 1000 * mpp) < 0.01)
    }

    @Test func theGridFramesAreAsWideAsTheOldPictures() {
        for cell in layout(5).cells.dropFirst() {
            #expect(abs(cell.frame.size.x - 434.667 * mpp) < 0.01, "\(cell.frame.id)")
        }
    }

    @Test func theGridColumnsSitWhereTheOldPageHadThem() {
        let xs = layout(5, create: false).cells.dropFirst().prefix(3).map(\.frame.center.x)
        let firstMiddle: Float = 108 + 217.333
        let figmaXs: [Float] = [firstMiddle, firstMiddle + 466.667, firstMiddle + 2 * 466.667]
        let expected = figmaXs.map { FigmaWall.wallX(figma: $0) }
        for (x, want) in zip(xs, expected) { #expect(abs(x - want) < 0.001) }
    }

    @Test func theHeroStartsAtTheOldTopSpace() {
        let hero = layout(3).cells[0].frame
        #expect(abs(hero.center.y + hero.size.y / 2 - FigmaWall.wallY(figma: 165)) < 0.001)
    }

    @Test func theStartButtonHangsFromTheRightEdgeOfTheHero() {
        let layout = layout(3)
        let hero = layout.cells[0].frame
        #expect(abs(layout.heroButtonRightX - (hero.center.x + hero.size.x / 2)) < 0.001)
    }

    @Test func theGridLabelStartsWhereTheOldTitleDid() {
        #expect(abs(layout(3).gridLabelLeftX - FigmaWall.wallX(figma: 108)) < 0.001)
    }
}
