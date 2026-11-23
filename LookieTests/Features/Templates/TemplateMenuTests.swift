//
//  TemplateMenuTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct TemplateMenuTests {
    private struct FixedQuest: QuestSource {
        let id: String
        func quest(on date: Date) -> Quest { Quest(id: id, title: id) }
    }

    private let anyQuest = Quest(id: "tpl-29-apple", title: "Apel")

    @Test func showsTodaysQuestFirstAsATemplate() {
        let menu = TemplateMenu(quest: anyQuest)
        #expect(menu.quest?.id == "tpl-29-apple")
        #expect(menu.quest == TemplateCatalog.design(id: "tpl-29-apple"))
    }

    @Test func questComesFromTheSourceForTheDate() {
        let date = Date(timeIntervalSince1970: 20_768 * 86_400 + 43_200)
        let source = DailyQuestSource(calendar: utc)
        let menu = TemplateMenu(date: date, source: source)
        #expect(menu.quest?.id == source.quest(on: date).id)
    }

    @Test func aQuestOutsideTheCatalogHidesTheCard() {
        let menu = TemplateMenu(quest: Quest(id: "gone", title: "Gone"))
        #expect(menu.quest == nil)
        #expect(!menu.levels.isEmpty)
    }

    @Test func listsAllThirtyNineTemplatesOnceInFourLevels() {
        let menu = TemplateMenu(quest: anyQuest)
        let ids = menu.levels.flatMap(\.designs).map(\.id)
        #expect(ids.count == 39)
        #expect(Set(ids).count == 39)
        #expect(menu.levels.map(\.number) == [1, 2, 3, 4])
    }

    @Test func designsListsEveryTemplateOnceWithoutLevels() {
        let menu = TemplateMenu(quest: anyQuest)
        #expect(Set(menu.designs.map(\.id)) == Set(TemplateCatalog.all.map(\.id)))
        #expect(menu.designs.count == TemplateCatalog.all.count)
    }

    @Test func eachLevelHoldsOnlyItsOwnTemplates() {
        for level in TemplateMenu(quest: anyQuest).levels {
            #expect(!level.designs.isEmpty)
            #expect(level.designs.allSatisfy { $0.level == level.number })
        }
    }

    @Test func everyDayOfAYearHasAQuestCardOnThePicker() {
        let source = DailyQuestSource(calendar: utc)
        for day in 20_400..<20_765 {
            let date = Date(timeIntervalSince1970: TimeInterval(day) * 86_400 + 43_200)
            #expect(TemplateMenu(date: date, source: source).quest != nil)
        }
    }

    @Test func aFixedSourceIsUsedAsItIs() {
        let menu = TemplateMenu(date: Date(), source: FixedQuest(id: "tpl-39-sun"))
        #expect(menu.quest?.id == "tpl-39-sun")
    }

    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }
}
