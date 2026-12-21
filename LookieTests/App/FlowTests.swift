//
//  FlowTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct FlowTests {
    // MARK: The whole trip

    @Test func theChildCanWalkFromHomeToTheGalleryAndTheReport() {
        let router = AppRouter()
        let draftID = UUID()

        router.go(Flow.paint)
        #expect(router.route == .templates)

        router.go(Flow.picked(.template(id: "tpl-29-apple")))
        #expect(router.route == .instruction(templateID: "tpl-29-apple"))

        router.go(Flow.ready(templateID: "tpl-29-apple"))
        #expect(router.route == .canvas(templateID: "tpl-29-apple"))

        router.go(Flow.saved(draftID: draftID))
        #expect(router.route == .review(draftID: draftID))

        router.go(Flow.afterReview(.saved(draftID), templateID: "tpl-29-apple"))
        #expect(router.route == .gallery3D(start: 0, justHung: true))

        router.home()
        router.go(.report)
        #expect(router.route == .report)
    }

    @Test func aFreeCanvasKeepsNoTemplateAllTheWay() {
        let router = AppRouter()
        router.go(Flow.picked(.freeCanvas))
        #expect(router.route == .instruction(templateID: nil))
        router.go(Flow.ready(templateID: nil))
        #expect(router.route == .canvas(templateID: nil))
    }

    @Test func againStartsANewCanvasOfTheSamePicture() {
        #expect(Flow.afterReview(.again, templateID: "tpl-29-apple") == .canvas(templateID: "tpl-29-apple"))
        #expect(Flow.afterReview(.again, templateID: nil) == .canvas(templateID: nil))
    }

    @Test func throwingThePaintingAwayGoesHome() {
        #expect(Flow.afterReview(.discarded, templateID: "x") == .home)
    }

    @Test func savingHangsThePaintingFirstInTheHall() {
        #expect(Flow.afterReview(.saved(UUID()), templateID: "x") == .gallery3D(start: 0, justHung: true))
    }

    // MARK: Looking at one painting

    @Test func aPaintingOpensFromEachPageAndGoesBackToThatPage() {
        let id = UUID()
        let origins: [ViewOrigin] = [.gallery3D(index: 3), .report]
        for origin in origins {
            let router = AppRouter()
            router.go(origin.route)
            router.go(Flow.open(id, from: origin))
            #expect(router.route == .viewPainting(id: id, origin: origin))
            router.go(Flow.closed(origin))
            #expect(router.route == origin.route)
        }
    }

    @Test func backFromThePaintingReturnsToTheHallOnTheSamePicture() {
        #expect(Flow.closed(.gallery3D(index: 3)) == .gallery3D(start: 3, justHung: false))
        #expect(Flow.closed(.report) == .report)
    }

    @Test func removingAPaintingReturnsToWhereTheChildCameFrom() {
        #expect(Flow.afterRemoval(.gallery3D(index: 2)) == .gallery3D(start: 2, justHung: false))
        #expect(Flow.afterRemoval(.report) == .report)
    }

    @Test func thePaintingPageUsesTheCameraForHands() {
        for origin in [ViewOrigin.gallery3D(index: 0), .report] {
            #expect(Flow.open(UUID(), from: origin).usesCamera)
        }
    }

    // MARK: The camera

    @Test func onlyGetReadyTheCanvasReviewTheGalleryAndThePaintingUseTheCamera() {
        #expect(Route.instruction(templateID: nil).usesCamera)
        #expect(Route.canvas(templateID: "a").usesCamera)
        #expect(Route.review(draftID: UUID()).usesCamera)
        #expect(!Route.home.usesCamera)
        #expect(!Route.templates.usesCamera)
        #expect(Route.gallery3D(start: 0, justHung: true).usesCamera)
        #expect(!Route.report.usesCamera)
        #expect(Route.viewPainting(id: UUID(), origin: .report).usesCamera)
    }

    @Test func everyStepOfTheTripKeepsOrDropsTheCameraAsIntended() {
        let draftID = UUID()
        let trip: [(Route, Bool)] = [
            (Flow.paint, false),
            (Flow.picked(.freeCanvas), true),
            (Flow.ready(templateID: nil), true),
            (Flow.saved(draftID: draftID), true),
            (Flow.afterReview(.again, templateID: nil), true),
            (Flow.afterReview(.saved(draftID), templateID: nil), true),
        ]
        for (route, camera) in trip { #expect(route.usesCamera == camera, "\(route)") }
    }

    // MARK: What the picker saves

    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    @Test func aPictureFromThePickerGetsAStarInTheGallery() {
        let menu = TemplateMenu(quest: Quest(id: "tpl-29-apple", title: "Apel"))
        for design in menu.levels.flatMap(\.designs) {
            let painting = Painting(templateID: TemplateChoice.template(id: design.id).templateID, paintedAt: Date())
            #expect(GalleryTile(painting).hasStar, "\(design.id)")
            #expect(painting.templateID.flatMap(TemplateCatalog.design(id:)) != nil)
        }
    }

    @Test func aFreeCanvasGetsNoStarInTheGallery() {
        let painting = Painting(templateID: TemplateChoice.freeCanvas.templateID, paintedAt: Date())
        #expect(!GalleryTile(painting).hasStar)
    }

    @Test func theQuestCardSavesTheSameIdTheReportCountsAsTheQuest() throws {
        let source = DailyQuestSource(calendar: utc)
        let day = Date(timeIntervalSince1970: 20_768 * 86_400 + 43_200)
        let menu = TemplateMenu(date: day, source: source)
        let quest = try #require(menu.quest)
        let painting = Painting(templateID: TemplateChoice.template(id: quest.id).templateID, paintedAt: day)
        #expect(painting.templateID == source.quest(on: day).id)
        #expect([painting].questDays(source: source, calendar: utc) == [utc.startOfDay(for: day)])
    }

    @Test func anotherPictureOnThatDayGetsNoReportStarButStillAGalleryStar() {
        let source = DailyQuestSource(calendar: utc)
        let day = Date(timeIntervalSince1970: 20_768 * 86_400 + 43_200)
        let other = TemplateCatalog.all.first { $0.id != source.quest(on: day).id }!
        let painting = Painting(templateID: other.id, paintedAt: day)
        #expect([painting].questDays(source: source, calendar: utc).isEmpty)
        #expect(GalleryTile(painting).hasStar)
    }

    @Test func theTemplateIdSurvivesTheCanvasAndTheReviewDraft() {
        let choice = TemplateChoice.template(id: "tpl-29-apple")
        let draft = ReviewDraft.sample(templateID: choice.templateID)
        #expect(draft.painting.templateID == "tpl-29-apple")
        #expect(Flow.afterReview(.again, templateID: draft.templateID) == .canvas(templateID: "tpl-29-apple"))
    }

    @Test func goingOnWithAPaintingSkipsCalibration() {
        #expect(Flow.resumed(templateID: "tpl-29-apple") == .canvas(templateID: "tpl-29-apple"))
        #expect(Flow.resumed(templateID: nil) == .canvas(templateID: nil))
    }
}
