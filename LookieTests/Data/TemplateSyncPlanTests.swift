//
//  TemplateSyncPlanTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct TemplateSyncPlanTests {
    private func template(_ seconds: TimeInterval = 0, deleted: Bool = false, id: UUID = UUID()) -> CustomTemplate {
        CustomTemplate(id: id, title: "T", paths: ["M 0 0 L 9 9"], createdAt: Date(timeIntervalSince1970: seconds),
                       deletedAt: deleted ? Date(timeIntervalSince1970: 99) : nil)
    }

    @Test func newLocalTemplateIsPushed() {
        let mine = template()
        #expect(TemplateSyncPlan.actions(local: [LocalTemplateState(template: mine, pushed: false)], remote: []) == [.push(mine.id)])
    }

    @Test func pushedTemplateThatIsOnlineNeedsNothing() {
        let mine = template()
        #expect(TemplateSyncPlan.actions(local: [LocalTemplateState(template: mine, pushed: true)], remote: [mine]).isEmpty)
    }

    @Test func localDeleteIsPushedOnlyWhenOnlineIsLive() {
        let id = UUID()
        let deleted = template(deleted: true, id: id)
        #expect(TemplateSyncPlan.actions(local: [LocalTemplateState(template: deleted, pushed: false)], remote: [template(id: id)]) == [.push(id)])
        #expect(TemplateSyncPlan.actions(local: [LocalTemplateState(template: deleted, pushed: false)], remote: []).isEmpty)
    }

    @Test func onlineDeleteWins() {
        let id = UUID()
        let actions = TemplateSyncPlan.actions(local: [LocalTemplateState(template: template(id: id), pushed: false)],
                                               remote: [template(deleted: true, id: id)])
        #expect(actions == [.applyRemoteTombstone(id)])
    }

    @Test func missingTemplatesAreDownloadedNewestFirst() {
        let old = template(1), new = template(2), gone = template(3, deleted: true)
        #expect(TemplateSyncPlan.actions(local: [], remote: [old, gone, new]) == [.download(new.id), .download(old.id)])
    }
}
