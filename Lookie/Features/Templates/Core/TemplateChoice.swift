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

    var templateID: String? {
        switch self {
        case .template(let id): id
        case .freeCanvas: nil
        }
    }

    var route: Route { .instruction(templateID: templateID) }
}
