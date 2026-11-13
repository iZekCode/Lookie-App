//
//  TemplateMakerRegistry.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

// PROTOTYPE (branch prototype/custom-template-lab): not production code yet.

import Foundation

// PROTOTYPE: pictures a child made with "Buat sendiri", kept in memory only until the app quits.
nonisolated enum TemplateMakerRegistry {
    nonisolated(unsafe) private static var made: [TemplateDesign] = []

    static var designs: [TemplateDesign] { made }

    static func add(_ design: TemplateDesign) { made.insert(design, at: 0) }

    static func design(id: String) -> TemplateDesign? { made.first { $0.id == id } }
}
