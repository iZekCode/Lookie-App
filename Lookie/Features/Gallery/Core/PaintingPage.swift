//
//  PaintingPage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// What the one-painting page is doing: waiting for the picture, asking before a removal, removing, or telling a removal did not work.
nonisolated struct PaintingPage: Equatable, Sendable {
    enum Picture: Equatable, Sendable {
        case loading
        case shown
        case missing
    }

    enum Removal: Equatable, Sendable {
        case idle
        case working
        case failed
    }

    let id: Painting.ID
    private(set) var picture = Picture.loading
    private(set) var removal = Removal.idle
    private(set) var ask = RemovalAsk()

    init(id: Painting.ID) { self.id = id }

    var isAsking: Bool { ask.isAsking }

    // The buttons ignore touches while a removal is running.
    var isBusy: Bool { removal == .working }

    mutating func pictureLoaded(found: Bool) { picture = found ? .shown : .missing }

    mutating func askToRemove() {
        guard !isBusy else { return }
        removal = .idle
        ask.ask(about: id)
    }

    mutating func keep() { ask.cancel() }

    // Returns the painting to remove, once; a second press while it is being removed gets nothing.
    mutating func confirmRemoval() -> Painting.ID? {
        guard !isBusy, let target = ask.confirm() else { return nil }
        removal = .working
        return target
    }

    // True when the page should leave because the painting is gone.
    mutating func removalFinished(succeeded: Bool) -> Bool {
        removal = succeeded ? .idle : .failed
        return succeeded
    }
}
