//
//  GalleryRoomWallTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SceneKit
import Testing
@testable import Lookie

@MainActor
struct GalleryRoomWallTests {
    private func frames() -> [WallFrame] {
        [WallFrame(id: "a", center: [0, 2], scale: 1, shape: .landscape),
         WallFrame(id: "b", center: [2, 2], scale: 1, shape: .portrait)]
    }

    @Test func showWallBuildsOneNodePerFrame() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        #expect(room.wallFrameIDs == ["a", "b"])
        #expect(room.wallFrameNode("a") != nil)
    }

    @Test func showWallAgainReplacesTheFrames() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        room.showWall([WallFrame(id: "c", center: [0, 2], scale: 1, shape: .landscape)])
        #expect(room.wallFrameIDs == ["c"])
    }

    @Test func moveWallMovesTheWall() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        room.moveWall(y: 1.5)
        #expect(room.wallOffset == 1.5)
    }

    @Test func hangingPaintingsClearsTheWall() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        room.hang([UUID(), UUID()])
        #expect(room.wallFrameIDs.isEmpty)
        #expect(room.wallOffset == 0)
    }

    @Test func showWallClearsHangingPaintings() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang([UUID(), UUID(), UUID()])
        room.showWall(frames())
        #expect(room.hungCount == 0)
    }

    @Test func aPortraitFrameIsTallerThanWide() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        #expect(room.paperSize(of: "b").y > room.paperSize(of: "b").x)
        #expect(room.paperSize(of: "a").x > room.paperSize(of: "a").y)
    }

    @Test func thePopupFrameIsRemovedWithNil() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showPopup(WallFrame(id: "p", center: [0, 2], scale: 2, shape: .landscape), depth: 3)
        #expect(room.hasPopup)
        room.showPopup(nil, depth: 3)
        #expect(!room.hasPopup)
    }

    @Test func theCameraStandsInTheEmptyRoomInWallMode() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        #expect(abs(room.cameraNode.position.x - GalleryRoomLayout.cameraX(room: 1)) < 0.0001)
    }

    private func materials(of node: SCNNode) -> [SCNMaterial] {
        var all: [SCNMaterial] = []
        node.enumerateHierarchy { child, _ in if !child.isHidden { all += child.geometry?.materials ?? [] } }
        return all
    }

    @Test func wallFramesDrawOverTheFloor() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        let all = materials(of: try #require(room.wallFrameNode("a")))
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { !$0.readsFromDepthBuffer })
    }

    @Test func hungPaintingsStillUseTheDepthBuffer() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        room.hang([UUID()])
        let all = materials(of: try #require(room.hungFrameNode(0)))
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { $0.readsFromDepthBuffer })
    }
}
