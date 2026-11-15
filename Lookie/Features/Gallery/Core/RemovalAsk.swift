//
//  RemovalAsk.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Asking before a painting goes away: nothing is removed until the child says yes to the question.
nonisolated struct RemovalAsk: Equatable, Sendable {
    private(set) var pending: Painting.ID?

    var isAsking: Bool { pending != nil }

    // Asking about another painting replaces the question, so a yes only ever means the one on screen.
    mutating func ask(about id: Painting.ID) { pending = id }

    mutating func cancel() { pending = nil }

    // Returns the painting to remove, once, and closes the question.
    mutating func confirm() -> Painting.ID? {
        defer { pending = nil }
        return pending
    }
}
