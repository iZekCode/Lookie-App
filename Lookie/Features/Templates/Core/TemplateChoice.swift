//
//  TemplateChoice.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// What the child tapped on the picker: a picture to trace or a free canvas.
nonisolated enum TemplateChoice: Equatable, Sendable {
    case template(id: String)
    case freeCanvas

    // The id saved with the painting; a free canvas has none.
    var templateID: String? {
        switch self {
        case .template(let id): id
        case .freeCanvas: nil
        }
    }

    // Every choice goes through Get ready before the canvas.
    var route: Route { .instruction(templateID: templateID) }
}
