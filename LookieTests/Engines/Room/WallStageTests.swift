//
//  WallStageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import CoreGraphics
import Foundation
import Testing
@testable import Lookie

@MainActor
struct WallStageTests {
    private let size = CGSize(width: 1600, height: 1000)

    private func stage() async throws -> WallStage {
        let room = try #require(await GalleryRoom.load())
        let stage = WallStage(room: room)
        stage.setViewSize(size)
        return stage
    }

    private func frame(_ id: String, x: Float = 0, y: Float? = nil, scale: Float = 1) -> WallFrame {
        WallFrame(id: id, center: [x, y ?? GalleryRoomLayout.cameraHeight(aspect: 1.6)], scale: scale, shape: .landscape)
    }

    @Test func aFrameAtTheMiddleOfTheWallIsCentredOnTheScreen() async throws {
        let stage = try await stage()
        stage.show([frame("a")])
        let rect = stage.rect(of: "a")
        #expect(abs(rect.midX - 0.5) < 0.0001)
        #expect(abs(rect.midY - 0.5) < 0.0001)
    }

    @Test func draggingUpMovesTheFramesUp() async throws {
        let stage = try await stage()
        stage.show([frame("a")], scrollLimit: 10)
        let before = stage.rect(of: "a").midY
        stage.dragged(by: 100)
        #expect(stage.offset > 0)
        #expect(stage.rect(of: "a").midY < before)
        #expect(stage.room.wallOffset == stage.offset)
    }

    @Test func aFingerAcrossTheScreenMovesTheWallTheSameDistanceUnderIt() async throws {
        let stage = try await stage()
        stage.show([frame("a")], scrollLimit: 10)
        let before = stage.rect(of: "a").midY
        stage.dragged(by: 100)
        #expect(abs((before - stage.rect(of: "a").midY) - 100.0 / 1000) < 0.002)
    }

    @Test func idAtFindsTheFrameUnderAPoint() async throws {
        let stage = try await stage()
        stage.show([frame("a"), frame("b", x: 2.5)])
        #expect(stage.id(at: CGPoint(x: 0.5, y: 0.5)) == "a")
        let b = stage.rect(of: "b")
        #expect(stage.id(at: CGPoint(x: b.midX, y: b.midY)) == "b")
        #expect(stage.id(at: CGPoint(x: 0.01, y: 0.01)) == nil)
    }

    @Test func aReleasedFlingStopsInsideTheLimit() async throws {
        let stage = try await stage()
        stage.show([frame("a")], scrollLimit: 1)
        stage.dragged(by: 50)
        stage.released(velocity: 3000)
        var date = Date(timeIntervalSinceReferenceDate: 0)
        stage.tick(date)
        for _ in 0..<600 {
            date = date.addingTimeInterval(1.0 / 60)
            stage.tick(date)
        }
        #expect(!stage.needsTick)
        #expect(stage.offset <= 1 && stage.offset > 0.99)
    }

    @Test func theNearPopupIsHitFirstAndIsBigger() async throws {
        let stage = try await stage()
        stage.show([frame("a")])
        stage.showPopup(frame("p", scale: 2), depth: 3)
        #expect(stage.id(at: CGPoint(x: 0.5, y: 0.5)) == "p")
        #expect(stage.popupRect.width > stage.rect(of: "a").width * 2)
        stage.showPopup(nil, depth: 3)
        #expect(stage.id(at: CGPoint(x: 0.5, y: 0.5)) == "a")
    }

    @Test func showingNewFramesStartsAtTheTop() async throws {
        let stage = try await stage()
        stage.show([frame("a")], scrollLimit: 10)
        stage.dragged(by: 200)
        stage.show([frame("b")], scrollLimit: 10)
        #expect(stage.offset == 0)
    }
}
