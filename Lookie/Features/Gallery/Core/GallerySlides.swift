//
//  GallerySlides.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation

// Cuts the row of paintings into room slides: the first room holds two frames (the window and aquarium take the rest of the wall), every room after it holds four.
nonisolated struct GallerySlides: Equatable, Sendable {
    static let firstCapacity = 2
    static let laterCapacity = 4

    let paintingCount: Int

    init(paintingCount: Int) {
        self.paintingCount = max(paintingCount, 0)
    }

    // At least one slide, so an empty gallery still shows a wall.
    var slideCount: Int {
        guard paintingCount > Self.firstCapacity else { return 1 }
        let rest = paintingCount - Self.firstCapacity
        return 1 + (rest + Self.laterCapacity - 1) / Self.laterCapacity
    }

    // The places in the painting row that hang on this slide; empty when the slide does not exist.
    func paintings(on slide: Int) -> Range<Int> {
        guard slide >= 0 else { return paintingCount..<paintingCount }
        let start = slide == 0 ? 0 : Self.firstCapacity + (slide - 1) * Self.laterCapacity
        let capacity = slide == 0 ? Self.firstCapacity : Self.laterCapacity
        return min(start, paintingCount)..<min(start + capacity, paintingCount)
    }

    // The slide a painting hangs on, so coming back from a painting lands on the same wall.
    func slide(containing index: Int) -> Int {
        guard index >= Self.firstCapacity else { return 0 }
        return min(1 + (index - Self.firstCapacity) / Self.laterCapacity, slideCount - 1)
    }

    // Moves along the slides, stopping at either end.
    func stepped(from slide: Int, by steps: Int) -> Int {
        min(max(slide + steps, 0), slideCount - 1)
    }
}
