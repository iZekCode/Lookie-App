//
//  CanvasDraftTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Foundation
import Testing
import simd
@testable import Lookie

struct CanvasDraftTests {
    private func hand(_ point: SIMD2<Float>) -> SessionRecorder.Hand {
        SessionRecorder.Hand(slot: 0, pose: .fist, painting: true, canvas: point)
    }

    private func draft(_ recorder: SessionRecorder = SessionRecorder(mirrored: true),
                       guide: VoiceGuide.Memory? = nil) -> CanvasDraft {
        return CanvasDraft(id: UUID(), templateID: "tpl-29-apple", startedAt: Date(timeIntervalSince1970: 100), strokeCount: 4,
                           tools: [.bee, .snail], settings: CanvasDraft.Settings(cameraMode: .off), recorder: recorder, guide: guide, celebrated: true)
    }

    private func reopened(_ draft: CanvasDraft) throws -> CanvasDraft {
        try PropertyListDecoder().decode(CanvasDraft.self, from: PropertyListEncoder().encode(draft))
    }

    @Test func theFrogInAHandComesBack() throws {
        var before = draft()
        before.tools = [.frog, .ladybug]
        #expect(try reopened(before).tools == [.frog, .ladybug])
    }

    @Test func everythingComesBackFromDisk() throws {
        let before = draft()
        let after = try reopened(before)
        #expect(after.id == before.id)
        #expect(after.templateID == before.templateID)
        #expect(after.startedAt == before.startedAt)
        #expect(after.strokeCount == 4)
        #expect(after.tools == [.bee, .snail])
        #expect(after.settings == before.settings)
        #expect(after.celebrated)
        #expect(after.isUsable)
    }

    @Test func anEmptyPaintingOrAnotherVersionIsNotUsable() {
        var empty = draft()
        empty.strokeCount = 0
        #expect(!empty.isUsable)
        var old = draft()
        old.version = 0
        #expect(!old.isUsable)
    }

    @Test func theReportCountsTheTimeBeforeAndAfterTheAppWasClosed() throws {
        var recorder = SessionRecorder(mirrored: true)
        for _ in 0..<10 { recorder.record(hands: [hand(SIMD2(0.1, 0.1))], dt: 1) }
        var again = try reopened(draft(recorder)).recorder
        for _ in 0..<5 { again.record(hands: [hand(SIMD2(0.9, 0.9))], dt: 1) }
        let stats = try #require(again.finish())
        #expect(stats.duration == 15)
        #expect(stats.pinchSeconds[.left] == 15)
        #expect(stats.heatmap.filter { $0 > 0 }.sorted() == [500, 1000])
        #expect(stats.sideHeatmaps[.left] == stats.heatmap)
    }

    @Test func aDraftBeforeAnyTracingStillFitsOnDisk() throws {
        let guide = try #require(VoiceGuide(lines: [[SIMD2(0, 0), SIMD2(3, 0)]]))
        #expect(try reopened(draft(guide: guide.memory)).guide == guide.memory)
    }

    @Test func aDraftFromBeforeTheSettingsMovedStillOpens() throws {
        let format = PropertyListSerialization.PropertyListFormat.binary
        let data = try PropertyListEncoder().encode(draft())
        var plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        plist["settings"] = ["characterSize": 1.2, "sensitivity": 2.0, "musicVolume": 0.5, "effectsVolume": 1.0,
                             "voiceVolume": 1.0, "cameraMode": "off"] as [String: Any]
        let old = try PropertyListSerialization.data(fromPropertyList: plist, format: format, options: 0)
        let opened = try PropertyListDecoder().decode(CanvasDraft.self, from: old)
        #expect(opened.isUsable)
        #expect(opened.settings.cameraMode == .off)
    }
}
