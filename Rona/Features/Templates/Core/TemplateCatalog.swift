//
//  TemplateCatalog.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Every template, all open from the start. `authored` keeps the order they were written in, which the daily quest depends on; `all` is the same list sorted easy to hard for the list page.
nonisolated enum TemplateCatalog {
    // Only ever add new templates at the end of this list, and add a release to `QuestPool.current` at the same time.
    static let authored: [TemplateDesign] = {
        let shapes = TemplateKind.allCases.map {
            TemplateDesign(id: $0.id, title: $0.title, level: $0.level, art: $0.art)
        }
        return shapes + TemplateDesign.firstPictures + TemplateDesign.pictures + TemplateDesign.svgPictures
    }()

    static let all: [TemplateDesign] = authored.enumerated()
        .sorted { ($0.element.level, $0.offset) < ($1.element.level, $1.offset) }
        .map(\.element)

    private static let byID: [String: TemplateDesign] = Dictionary(authored.map { ($0.id, $0) }) { first, _ in first }

    static func design(id: String) -> TemplateDesign? { byID[id] ?? TemplateMakerRegistry.design(id: id) }

    // The abstract shape with this id, if it is one (old paintings store those ids).
    static func kind(id: String) -> TemplateKind? { TemplateKind(rawValue: id) }

    static var levels: [Int] { Array(Set(all.map(\.level))).sorted() }
}
