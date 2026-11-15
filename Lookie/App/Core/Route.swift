//
//  Route.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import Foundation

// Remembers which page opened a painting, so the back button returns there.
nonisolated enum ViewOrigin: Hashable, Sendable {
    case gallery3D(index: Int)
    case gallery2D
    case report

    var route: Route {
        switch self {
        case .gallery3D(let index): .gallery3D(start: index, justHung: false)
        case .gallery2D: .gallery2D
        case .report: .report
        }
    }
}

// Every full-screen page in the app; each one carries only ids, not pictures.
nonisolated enum Route: Hashable, Sendable {
    case home
    case templates
    case instruction(templateID: String?)
    case canvas(templateID: String?)
    case review(draftID: UUID)
    case gallery3D(start: Int, justHung: Bool)
    case gallery2D
    case viewPainting(id: UUID, origin: ViewOrigin)
    case report
    case performanceGate

    var isCanvas: Bool {
        if case .canvas = self { return true }
        return false
    }

    var isReview: Bool {
        if case .review = self { return true }
        return false
    }

    // The song behind each page: the home page has its own, every other page shares one, and the developer gate has none.
    var music: MusicTrack? {
        switch self {
        case .home: .home
        case .performanceGate: nil
        default: .everywhere
        }
    }

    // The pages that read the camera; the app turns it off everywhere else.
    var usesCamera: Bool {
        switch self {
        case .instruction, .canvas, .review, .gallery3D, .viewPainting: true
        default: false
        }
    }
}
