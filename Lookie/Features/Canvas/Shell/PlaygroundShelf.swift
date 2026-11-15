//
//  PlaygroundShelf.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import Foundation

// Keeps the painting in progress while the review page is open, so going back to paint carries on where the child stopped.
@MainActor
final class PlaygroundShelf {
    static let shared = PlaygroundShelf()

    private var playground: Playground?

    func put(_ playground: Playground) { self.playground = playground }

    // Hands the kept painting back once, only when it is of the same picture; anything else is a fresh start.
    func take(templateID: String?) -> Playground? {
        guard let kept = playground, kept.templateID == templateID else { return nil }
        playground = nil
        kept.comesBack = true
        return kept
    }

    func clear() { playground = nil }
}
