//
//  TemplateWallLayout.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation

// Where the template frames hang on the wall: today's picture big at the top, then a grid of three columns that starts with "Buat Sendiri".
nonisolated struct TemplateWallLayout: Equatable, Sendable {
    struct Cell: Equatable, Sendable {
        enum Kind: Equatable, Sendable {
            case hero
            case create
            case design(Int)
        }

        let frame: WallFrame
        let kind: Kind
    }

    let cells: [Cell]
    // Wall height of the "Mulai melukis" button under the big picture, and of the "Coba Template Lainnya" label above the grid.
    let heroLabelY: Float
    let gridLabelY: Float
    // How far the content reaches, from the top of the big picture to the bottom of the last row, in metres.
    let contentHeight: Float

    static let heroScale: Float = 2.3
    static let gridScale: Float = 0.7
    static let columns: [Float] = [-1.9, 0, 1.9]
    static let rowPitch: Float = 1.15
    private static let bottomMargin: Float = 0.5

    init(designCount: Int, hasCreate: Bool, topY: Float) {
        let hero = WallFrame(id: "hero", center: [0, topY], scale: Self.heroScale, shape: .landscape)
        var cells = [Cell(frame: hero, kind: .hero)]
        let heroBottom = topY - hero.size.y / 2
        let heroLabel = heroBottom - 0.45
        let gridLabel = heroLabel - 0.9
        let cellHeight = GalleryRoomLayout.frameSize.y * Self.gridScale
        let firstRow = gridLabel - 0.6 - cellHeight / 2

        var kinds: [Cell.Kind] = hasCreate ? [.create] : []
        kinds += (0..<max(designCount, 0)).map { .design($0) }
        for (index, kind) in kinds.enumerated() {
            let id: String
            switch kind {
            case .hero: id = "hero"
            case .create: id = "create"
            case .design(let n): id = "design-\(n)"
            }
            let center = SIMD2<Float>(Self.columns[index % 3], firstRow - Float(index / 3) * Self.rowPitch)
            cells.append(Cell(frame: WallFrame(id: id, center: center, scale: Self.gridScale, shape: .landscape), kind: kind))
        }

        self.cells = cells
        heroLabelY = heroLabel
        gridLabelY = gridLabel
        let bottom = cells.map { $0.frame.center.y - $0.frame.size.y / 2 }.min() ?? heroBottom
        contentHeight = (topY + hero.size.y / 2) - bottom + Self.bottomMargin
    }

    // How far the wall can scroll up when this much of it shows on the screen.
    func scrollLimit(visibleHeight: Float) -> Float {
        max(contentHeight - visibleHeight, 0)
    }
}
