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

    // Where the middle of the soft shadow is, from the middle of the frame, in the frame holder's own directions (x right, y up).
    private func shadowMiddle(of node: SCNNode) -> SIMD3<Float>? {
        var found: SIMD3<Float>?
        node.enumerateHierarchy { child, _ in
            guard child.name == "Painting_Shadow", child.geometry != nil, !child.isHidden else { return }
            let (low, high) = child.boundingBox
            let middle = SCNVector3((low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2)
            let spot = child.convertPosition(middle, to: node)
            found = SIMD3(spot.x, spot.y, spot.z)
        }
        return found
    }

    @Test(arguments: [WallFrame.Shape.landscape, .portrait])
    func theShadowFallsBelowTheFrameNotBesideIt(shape: WallFrame.Shape) async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall([WallFrame(id: "a", center: [0, 2], scale: 1, shape: shape)])
        let node = try #require(room.wallFrameNode("a"))
        let middle = try #require(shadowMiddle(of: node))
        #expect(abs(middle.x) < 0.001, "\(shape)")
        #expect(middle.y < -0.01, "\(shape)")
    }

    // MARK: Frames from the room files

    private func visibleFrames(in room: GalleryRoom) -> [String] {
        var names: [String] = []
        room.scene.rootNode.enumerateHierarchy { node, _ in
            guard let name = node.name, name.hasPrefix("Frame_R"), !name.hasSuffix("_Artwork"), !name.hasSuffix("_Frame"),
                  !name.hasSuffix("_Shadow") else { return }
            var shown = true
            var up: SCNNode? = node
            while let current = up { shown = shown && !current.isHidden; up = current.parent }
            if shown { names.append(name) }
        }
        return names.sorted()
    }

    @Test func theRoomFilesCarryTheDesignersFramesAndNoneShowWithoutPaintings() async throws {
        let room = try #require(await GalleryRoom.load())
        #expect(visibleFrames(in: room).isEmpty)
        room.hang([])
        #expect(visibleFrames(in: room).isEmpty)
    }

    @Test func onlyFramesWithAPaintingShow() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang([UUID()])
        #expect(visibleFrames(in: room) == ["Frame_R1_00"])
        room.hang([UUID(), UUID(), UUID(), UUID()])
        #expect(visibleFrames(in: room) == ["Frame_R1_00", "Frame_R1_01", "Frame_R2_00", "Frame_R2_01"])
    }

    @Test func eachSlotsShadowComesOneMillimetreFurtherOutThanTheOneBefore() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang((0..<6).map { _ in UUID() })
        var depths: [Float] = []
        for place in 0..<6 {
            let node = try #require(room.hungFrameNode(place))
            var shadow: SCNNode?
            node.enumerateHierarchy { child, _ in if child.name?.hasPrefix("FrameShadow") == true { shadow = child } }
            let spot = try #require(shadow).convertPosition(SCNVector3Zero, to: nil)
            depths.append(spot.z)
        }
        // Room_01 has two slots and Room_02 four; the wall is at z 0 and the camera at positive z.
        #expect(abs(depths[1] - depths[0] - 0.001) < 0.0002)
        #expect(abs(depths[3] - depths[2] - 0.001) < 0.0002)
        #expect(abs(depths[4] - depths[3] - 0.001) < 0.0002)
        #expect(abs(depths[5] - depths[4] - 0.001) < 0.0002)
    }

    @Test func aFullGalleryFillsEverySlotInNameOrder() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang((0..<10).map { _ in UUID() })
        #expect(room.hungCount == 10)
        #expect(visibleFrames(in: room).count == 10)
        #expect(room.hungFrameNode(0)?.name == "Frame_R1_00")
        #expect(room.hungFrameNode(1)?.name == "Frame_R1_01")
        #expect(room.hungFrameNode(2)?.name == "Frame_R2_00")
        #expect(room.hungFrameNode(5)?.name == "Frame_R2_03")
    }

    @Test func eachFrameIsCentredWhereTheLayoutSaysItHangs() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang((0..<6).map { _ in UUID() })
        for place in 0..<6 {
            let node = try #require(room.hungFrameNode(place))
            var wood: SCNNode?
            node.enumerateHierarchy { child, _ in if child.name?.hasPrefix("FrameMesh") == true { wood = child } }
            let mesh = try #require(wood)
            let (low, high) = mesh.boundingBox
            let spot = mesh.convertPosition(SCNVector3((low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2), to: nil)
            let expected = GalleryRoomLayout.hangPoint(place: place)
            #expect(abs(spot.x - expected.x) < 0.001, "\(place)")
            #expect(abs(spot.y - expected.y) < 0.001, "\(place)")
        }
    }

    @Test func wallPagesShowNoFramesOfTheGallery() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang((0..<6).map { _ in UUID() })
        room.showWall(frames())
        #expect(visibleFrames(in: room).isEmpty)
    }

    @Test func theBeeFliesInFrontOfTheWallAndHigherThanTheFile() async throws {
        let room = try #require(await GalleryRoom.load())
        let lift = try #require(room.scene.rootNode.childNode(withName: "bee-lift", recursively: true))
        let bee = try #require(lift.childNode(withName: "Bee_Armature", recursively: false))
        // The file puts the bee's origin at x 1.13, 0.17 into the wall and 1.208 up; the scene's directions are x right, y up, z toward the viewer.
        let spot = bee.convertPosition(SCNVector3Zero, to: nil)
        #expect(abs(spot.x - 1.13) < 0.01)
        #expect(abs(spot.y - (1.2084 + 0.6)) < 0.01)
        #expect(abs(spot.z - (-(0.17 - 0.25))) < 0.01)
    }

    @Test func theAquariumWaterReachesUpToTheLid() async throws {
        let room = try #require(await GalleryRoom.load())
        let tank = try #require(room.scene.rootNode.childNode(withName: "Aquarium_Root_Dyn", recursively: true))
        let water = try #require(tank.childNode(withName: "Aquarium_Water", recursively: false))
        #expect(abs(water.scale.z - 1.15) < 0.0001)
        #expect(abs(water.scale.x - 1) < 0.0001)
    }

    @Test func theFirstRoomComesBackEmptyAfterTheGalleryOrAWallPage() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang((0..<10).map { _ in UUID() })
        room.focus(room: 2, animated: false)
        room.showFirstRoom()
        #expect(visibleFrames(in: room).isEmpty)
        #expect(room.hungCount == 0)
        #expect(abs(room.cameraNode.position.x - GalleryRoomLayout.cameraX(room: 0)) < 0.0001)

        room.showWall(frames())
        room.showFirstRoom()
        #expect(room.wallFrameIDs.isEmpty)
        #expect(abs(room.cameraNode.position.x - GalleryRoomLayout.cameraX(room: 0)) < 0.0001)
    }
}
