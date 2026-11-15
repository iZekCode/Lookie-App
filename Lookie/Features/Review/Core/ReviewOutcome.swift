//
//  ReviewOutcome.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// How the review page ended, so the app knows which page comes next.
nonisolated enum ReviewOutcome: Equatable, Sendable {
    case saved(UUID)
    case again
    case discarded
}
