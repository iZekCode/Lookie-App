//
//  Flow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Where each page of the painting trip sends the child next, kept in one place so a test can follow the whole trip.
nonisolated enum Flow {
    static let paint: Route = .templates

    static func picked(_ choice: TemplateChoice) -> Route { choice.route }

    static func ready(templateID: String?) -> Route { .canvas(templateID: templateID) }

    static func resumed(templateID: String?) -> Route { .canvas(templateID: templateID) }

    static func saved(draftID: UUID) -> Route { .review(draftID: draftID) }

    static func afterReview(_ outcome: ReviewOutcome, templateID: String?) -> Route {
        switch outcome {
        case .saved: .gallery3D(start: 0, justHung: true)
        case .again: .canvas(templateID: templateID)
        case .discarded: .home
        }
    }

    static func open(_ id: UUID, from origin: ViewOrigin) -> Route { .viewPainting(id: id, origin: origin) }

    static func closed(_ origin: ViewOrigin) -> Route { origin.route }

    static func afterRemoval(_ origin: ViewOrigin) -> Route { origin.route }
}
