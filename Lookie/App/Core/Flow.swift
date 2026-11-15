//
//  Flow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Where each page of the painting trip sends the child next, kept in one place so a test can follow the whole trip.
nonisolated enum Flow {
    // Home's paint button: pick a picture first.
    static let paint: Route = .templates

    // The picker's choice: stand in place before painting.
    static func picked(_ choice: TemplateChoice) -> Route { choice.route }

    // Get ready is done (ring full or skipped): paint.
    static func ready(templateID: String?) -> Route { .canvas(templateID: templateID) }

    // Save image on the canvas: look at the painting.
    static func saved(draftID: UUID) -> Route { .review(draftID: draftID) }

    // The review page is done: a saved painting hangs in the gallery; "again" is the same canvas, with the paint still on it; a thrown away painting goes home.
    static func afterReview(_ outcome: ReviewOutcome, templateID: String?) -> Route {
        switch outcome {
        case .saved: .gallery3D(start: 0, justHung: true)
        case .again: .canvas(templateID: templateID)
        case .discarded: .home
        }
    }

    // A painting was touched in the gallery or the report: show it full size, remembering the way back.
    static func open(_ id: UUID, from origin: ViewOrigin) -> Route { .viewPainting(id: id, origin: origin) }

    // The back button of the painting page: the page the child came from.
    static func closed(_ origin: ViewOrigin) -> Route { origin.route }

    // The painting was removed: the same page, which shows what is left (the hall stands on the next painting or the last one).
    static func afterRemoval(_ origin: ViewOrigin) -> Route { origin.route }
}
