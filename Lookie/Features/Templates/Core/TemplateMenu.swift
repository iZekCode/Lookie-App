//
//  TemplateMenu.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// What the picker shows: today's quest first, then every template by level; all are open and a free canvas is always there.
nonisolated struct TemplateMenu: Equatable, Sendable {
    nonisolated struct Level: Equatable, Identifiable, Sendable {
        let number: Int
        let designs: [TemplateDesign]

        var id: Int { number }
    }

    let quest: TemplateDesign?
    let levels: [Level]

    var designs: [TemplateDesign] { levels.flatMap(\.designs) }

    init(quest: Quest, catalog: [TemplateDesign] = TemplateCatalog.all) {
        self.quest = catalog.first { $0.id == quest.id }
        levels = Set(catalog.map(\.level)).sorted().map { number in
            Level(number: number, designs: catalog.filter { $0.level == number })
        }
    }

    init(date: Date, source: any QuestSource, catalog: [TemplateDesign] = TemplateCatalog.all) {
        self.init(quest: source.quest(on: date), catalog: catalog)
    }
}
