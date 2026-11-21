//
//  GalleryRoomWallTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import RealityKit
import UIKit
import Testing
@testable import Lookie

@MainActor
struct GalleryRoomWallTests {
    private func frames() -> [WallFrame] {
        [WallFrame(id: "a", center: [0, 2], scale: 1, shape: .landscape),
         WallFrame(id: "b", center: [2, 2], scale: 1, shape: .portrait)]
    }

    @Test func showWallBuildsOneEntityPerFrame() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        #expect(room.wallFrameIDs == ["a", "b"])
        #expect(room.wallFrame("a") != nil)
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

    @Test func theDimComesAndGoes() async throws {
        let room = try #require(await GalleryRoom.load())
        room.addDim(opacity: 0.55)
        #expect(room.hasDim)
        room.removeDim()
        #expect(!room.hasDim)
    }

    @Test func theDimIsDrawnThickerButStaysBetweenNoneAndFull() {
        #expect(GalleryRoom.dimStrength(0) == 0)
        #expect(abs(GalleryRoom.dimStrength(1) - 1) < 0.0001)
        #expect(GalleryRoom.dimStrength(0.5) > 0.5)
        #expect(GalleryRoom.dimStrength(0.5) < 0.7)
    }

    @Test func theCameraStandsInTheEmptyRoomInWallMode() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        #expect(abs(room.camera.position.x - GalleryRoomLayout.cameraX(room: 1)) < 0.0001)
    }

    @Test func theRoomsMoveToTheNewestViewAndBackWhenItGoes() async throws {
        let room = try #require(await GalleryRoom.load())
        let first = Entity(), second = Entity()
        room.claim(first)
        room.claim(second)
        #expect(room.root.parent === second)
        room.release(second)
        #expect(room.root.parent === first)
        room.release(first)
        #expect(room.root.parent === first)
    }

    private func materials(of entity: Entity) -> [UnlitMaterial] {
        var all: [UnlitMaterial] = []
        RealityRoomKit.visit(entity) { child in
            guard child.isEnabled, let model = child.components[ModelComponent.self] else { return }
            all += model.materials.compactMap { $0 as? UnlitMaterial }
        }
        return all
    }

    @Test func wallFramesDrawOverTheFloor() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        let all = materials(of: try #require(room.wallFrame("a")))
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { !$0.readsDepth })
    }

    @Test func hungPaintingsStillUseTheDepthBuffer() async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall(frames())
        room.hang([UUID()])
        let all = materials(of: try #require(room.hungFrame(0)))
        #expect(!all.isEmpty)
        #expect(all.allSatisfy { $0.readsDepth })
    }

    @Test func aPaperShowsAPictureAndGoesBlankAgain() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang([UUID()])
        let paper = try #require(room.hungPaper(0))
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 5)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 5))
        }
        paper.show(image)
        #expect(!paper.models.isEmpty)
        #expect(paper.models.allSatisfy { ($0.model?.materials.first as? UnlitMaterial)?.color.texture != nil })
        paper.show(nil)
        #expect(paper.models.allSatisfy { ($0.model?.materials.first as? UnlitMaterial)?.color.texture == nil })
    }

    private func shadowMiddle(of entity: Entity) -> SIMD3<Float>? {
        var found: SIMD3<Float>?
        RealityRoomKit.visit(entity) { child in
            guard child.name == "Painting_Shadow", child.components[ModelComponent.self] != nil, child.isEnabled else { return }
            found = child.visualBounds(relativeTo: entity).center
        }
        return found
    }

    @Test(arguments: [WallFrame.Shape.landscape, .portrait])
    func theShadowFallsBelowTheFrameNotBesideIt(shape: WallFrame.Shape) async throws {
        let room = try #require(await GalleryRoom.load())
        room.showWall([WallFrame(id: "a", center: [0, 2], scale: 1, shape: shape)])
        let entity = try #require(room.wallFrame("a"))
        let middle = try #require(shadowMiddle(of: entity))
        #expect(abs(middle.x) < 0.001, "\(shape)")
        #expect(middle.y < -0.01, "\(shape)")
    }

    // MARK: Frames from the room files

    private func visibleFrames(in room: GalleryRoom) -> [String] {
        var names: [String] = []
        RealityRoomKit.visit(room.root) { entity in
            let name = entity.name
            guard name.hasPrefix("Frame_R"), !name.hasSuffix("_Artwork"), !name.hasSuffix("_Frame"), !name.hasSuffix("_Shadow") else { return }
            var shown = true
            var up: Entity? = entity
            while let current = up { shown = shown && current.isEnabled; up = current.parent }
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
            let entity = try #require(room.hungFrame(place))
            var shadow: Entity?
            RealityRoomKit.visit(entity) { if $0.name.hasPrefix("FrameShadow") { shadow = $0 } }
            depths.append(try #require(shadow).position(relativeTo: nil).z)
        }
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
        #expect(room.hungFrame(0)?.name == "Frame_R1_00")
        #expect(room.hungFrame(1)?.name == "Frame_R1_01")
        #expect(room.hungFrame(2)?.name == "Frame_R2_00")
        #expect(room.hungFrame(5)?.name == "Frame_R2_03")
    }

    @Test func eachFrameIsCentredWhereTheLayoutSaysItHangs() async throws {
        let room = try #require(await GalleryRoom.load())
        room.hang((0..<6).map { _ in UUID() })
        for place in 0..<6 {
            let entity = try #require(room.hungFrame(place))
            var wood: Entity?
            RealityRoomKit.visit(entity) { if $0.name.hasPrefix("FrameMesh"), $0.components[ModelComponent.self] != nil { wood = $0 } }
            let spot = try #require(wood).visualBounds(relativeTo: nil).center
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
        let lift = try #require(room.root.findEntity(named: "bee-lift"))
        let bee = try #require(lift.children.first { $0.name == "Bee_Armature" })
        let spot = bee.position(relativeTo: nil)
        #expect(abs(spot.x - 1.13) < 0.01)
        #expect(abs(spot.y - (1.2084 + 0.6)) < 0.01)
        #expect(abs(spot.z - (-(0.17 - 0.25))) < 0.01)
    }

    @Test func theAquariumWaterReachesUpToTheLid() async throws {
        let room = try #require(await GalleryRoom.load())
        let tank = try #require(room.root.findEntity(named: "Aquarium_Root_Dyn"))
        let water = try #require(tank.children.first { $0.name == "Aquarium_Water" })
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
        #expect(abs(room.camera.position.x - GalleryRoomLayout.cameraX(room: 0)) < 0.0001)

        room.showWall(frames())
        room.showFirstRoom()
        #expect(room.wallFrameIDs.isEmpty)
        #expect(abs(room.camera.position.x - GalleryRoomLayout.cameraX(room: 0)) < 0.0001)
    }
}
