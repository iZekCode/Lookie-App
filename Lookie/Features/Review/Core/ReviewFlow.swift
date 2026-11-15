//
//  ReviewFlow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Where the review page is in saving: a choice is taken once, and a failed save can be tried again.
nonisolated struct ReviewFlow: Equatable, Sendable {
    nonisolated enum Step: Equatable, Sendable {
        case choosing
        case saving
        case failed
        case finished(ReviewOutcome)
    }

    private(set) var step: Step = .choosing

    var isBusy: Bool { step == .saving }
    var canChoose: Bool { step == .choosing || step == .failed }

    // Takes a choice and says whether the save must start now; a second press while busy or finished does nothing.
    mutating func choose(_ choice: ReviewChoice) -> Bool {
        guard canChoose else { return false }
        switch choice {
        case .save:
            step = .saving
            return true
        case .again:
            step = .finished(.again)
            return false
        case .discard:
            step = .finished(.discarded)
            return false
        }
    }

    mutating func saveSucceeded(id: UUID) {
        guard step == .saving else { return }
        step = .finished(.saved(id))
    }

    mutating func saveFailed() {
        guard step == .saving else { return }
        step = .failed
    }
}
