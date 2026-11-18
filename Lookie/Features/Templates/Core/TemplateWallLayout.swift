//
//  TemplateWallLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Where the template frames hang on the wall, the same as the old picker page: today's picture 1000 Figma points wide under a 165-point top space, the start button at its right edge, then two titled grids of three columns of 434.667-point frames: first the ones the child made (it starts with "Buat Sendiri"), then the built-in ones. Positions are Figma points turned into metres by `FigmaWall`.
nonisolated struct TemplateWallLayout: Equatable, Sendable {
    struct Cell: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            case hero
            case create
            case made(Int)
            case design(Int)
        }

        let frame: WallFrame
        let kind: Kind
    }

    let cells: [Cell]
    let heroLabelY: Float
    let madeLabelY: Float?
    let gridLabelY: Float
    let heroButtonRightX: Float
    let gridLabelLeftX: Float
    let contentHeight: Float

    private static let heroWidth: Float = 1000
    private static let heroTop: Float = 165
    private static let buttonGap: Float = 25
    private static let buttonHeight: Float = 96
    private static let titleGap: Float = 40
    private static let titleHeight: Float = 100
    private static let titleBelow: Float = 10
    private static let sectionGap: Float = 60
    private static let gridLeft: Float = 108
    private static let gridWidth: Float = 434.667
    private static let gridGap: Float = 32
    private static let bottomSpace: Float = 60

    init(madeCount: Int = 0, designCount: Int, hasCreate: Bool) {
        let mpp = FigmaWall.metresPerPoint
        let natural = GalleryRoomLayout.frameSize
        func frame(_ id: String, width: Float, left: Float, top: Float) -> WallFrame {
            let scale = width * mpp / natural.x
            let height = natural.y * scale / mpp
            return WallFrame(id: id, center: [FigmaWall.wallX(figma: left + width / 2), FigmaWall.wallY(figma: top + height / 2)],
                             scale: scale, shape: .landscape)
        }

        let hero = frame("hero", width: Self.heroWidth, left: (FigmaWall.width - Self.heroWidth) / 2, top: Self.heroTop)
        let heroHeight = hero.size.y / mpp
        let buttonTop = Self.heroTop + heroHeight + Self.buttonGap
        let cellHeight = natural.y * (Self.gridWidth * mpp / natural.x) / mpp

        var cells = [Cell(frame: hero, kind: .hero)]
        func hang(_ kinds: [Cell.Kind], top: Float) -> Float {
            for (index, kind) in kinds.enumerated() {
                let id: String
                switch kind {
                case .hero: id = "hero"
                case .create: id = "create"
                case .made(let n): id = "made-\(n)"
                case .design(let n): id = "design-\(n)"
                }
                let left = Self.gridLeft + Float(index % 3) * (Self.gridWidth + Self.gridGap)
                let rowTop = top + Float(index / 3) * (cellHeight + Self.gridGap)
                cells.append(Cell(frame: frame(id, width: Self.gridWidth, left: left, top: rowTop), kind: kind))
            }
            let rows = (kinds.count + 2) / 3
            return top + Float(rows) * cellHeight + Float(max(rows - 1, 0)) * Self.gridGap
        }

        var titleTop = buttonTop + Self.buttonHeight + Self.titleGap
        var madeTitleTop: Float?
        let madeKinds: [Cell.Kind] = (hasCreate ? [.create] : []) + (0..<max(madeCount, 0)).map { .made($0) }
        if !madeKinds.isEmpty {
            madeTitleTop = titleTop
            let madeBottom = hang(madeKinds, top: titleTop + Self.titleHeight + Self.titleBelow)
            titleTop = madeBottom + Self.sectionGap
        }
        _ = hang((0..<max(designCount, 0)).map { .design($0) }, top: titleTop + Self.titleHeight + Self.titleBelow)

        self.cells = cells
        heroLabelY = FigmaWall.wallY(figma: buttonTop + Self.buttonHeight / 2)
        madeLabelY = madeTitleTop.map { FigmaWall.wallY(figma: $0 + Self.titleHeight / 2) }
        gridLabelY = FigmaWall.wallY(figma: titleTop + Self.titleHeight / 2)
        heroButtonRightX = FigmaWall.wallX(figma: (FigmaWall.width + Self.heroWidth) / 2)
        gridLabelLeftX = FigmaWall.wallX(figma: Self.gridLeft)
        let lastBottom = cells.dropFirst().map { cell in
            FigmaWall.height / 2 - (cell.frame.center.y - GalleryRoomLayout.cameraHeight) / mpp + cell.frame.size.y / 2 / mpp
        }.max() ?? (Self.heroTop + heroHeight)
        contentHeight = (lastBottom + Self.bottomSpace) * mpp
    }

    func scrollLimit(visibleHeight: Float) -> Float {
        max(contentHeight - visibleHeight, 0)
    }
}
