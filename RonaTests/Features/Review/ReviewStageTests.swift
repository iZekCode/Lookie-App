//
//  ReviewStageTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
import simd
@testable import Rona

@MainActor
struct ReviewStageTests {
    private func makeStage(draft: ReviewDraft = .sample()) -> (ReviewStage, LocalGalleryStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "rona-stage-\(UUID().uuidString)", directoryHint: .isDirectory)
        let store = LocalGalleryStore(folder: folder)
        let stage = ReviewStage(draft: draft, saver: ReviewSaver(gallery: store, stats: store, layers: store))
        stage.layout(size: CGSize(width: 1600, height: 1000))
        return (stage, store, folder)
    }

    private func waitForOutcome(_ stage: ReviewStage) async {
        for _ in 0..<200 {
            if case .finished = stage.flow.step { return }
            if stage.flow.step == .failed { return }
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    @Test func choosingAgainFinishesAtOnceWithoutSaving() async throws {
        let (stage, store, folder) = makeStage()
        defer { try? FileManager.default.removeItem(at: folder) }
        var outcomes: [ReviewOutcome] = []
        stage.onFinish = { outcomes.append($0) }

        stage.choose(.again)
        stage.choose(.save)

        #expect(outcomes == [.again])
        #expect(try await store.paintings().isEmpty)
    }

    @Test func choosingSaveStoresThePaintingAndFinishesOnce() async throws {
        let draft = ReviewDraft.sample()
        let (stage, store, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }
        var outcomes: [ReviewOutcome] = []
        stage.onFinish = { outcomes.append($0) }

        stage.choose(.save)
        stage.choose(.save)
        await waitForOutcome(stage)

        #expect(outcomes == [.saved(draft.id)])
        #expect(try await store.paintings().map(\.id) == [draft.id])
    }

    @Test func aFailedSaveLetsTheChildTryAgain() async throws {
        struct Broken: GalleryRepository {
            struct Failure: Error {}
            func paintings() async throws -> [Painting] { [] }
            func imageData(for id: Painting.ID) async throws -> Data { throw Failure() }
            func save(_ painting: Painting, png: Data) async throws { throw Failure() }
            func delete(id: Painting.ID) async throws {}
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: "rona-stage-\(UUID().uuidString)", directoryHint: .isDirectory)
        let store = LocalGalleryStore(folder: folder)
        defer { try? FileManager.default.removeItem(at: folder) }
        let stage = ReviewStage(draft: .sample(), saver: ReviewSaver(gallery: Broken(), stats: store, layers: store))
        var outcomes: [ReviewOutcome] = []
        stage.onFinish = { outcomes.append($0) }

        stage.choose(.save)
        await waitForOutcome(stage)

        #expect(stage.flow.step == .failed)
        #expect(outcomes.isEmpty)
        #expect(stage.flow.canChoose)
    }

    @Test func aFistOnTheSheetPullsPaintAndLettingGoSpringsItHome() {
        let (stage, _, folder) = makeStage()
        defer { try? FileManager.default.removeItem(at: folder) }

        stage.pointer = SIMD2(0.5, 0.5)
        for step in 0..<30 {
            stage.pointer = SIMD2(0.5 + Float(step) * 0.005, 0.5)
            stage.tick(dt: 1.0 / 60)
        }
        #expect(stage.solver.maxDisplacement > 0.1)
        #expect(stage.gestures.state == .grabbing)

        stage.pointer = nil
        for _ in 0..<(60 * 8) { stage.tick(dt: 1.0 / 60) }
        #expect(stage.solver.isSleeping)
        #expect(stage.solver.displacement.allSatisfy { $0 == .zero })
    }

    @Test func viewPointsMapOntoTheSheet() {
        let (stage, _, folder) = makeStage()
        defer { try? FileManager.default.removeItem(at: folder) }

        let middle = stage.sheetPoint(fromView: SIMD2(0.5, 0.5))
        #expect(simd_length(middle) < 1e-5)
        let topLeft = stage.sheetPoint(fromView: SIMD2(0, 0))
        #expect(topLeft.x < 0 && topLeft.y > 0)
    }

    @Test func stoppingLetsTheSheetGoAndClearsTheHands() {
        let (stage, _, folder) = makeStage()
        defer { try? FileManager.default.removeItem(at: folder) }
        stage.pointer = SIMD2(0.5, 0.5)
        stage.tick(dt: 1.0 / 60)

        stage.stop()

        #expect(stage.pointer == nil)
        #expect(stage.cursors.isEmpty)
        #expect(stage.dwell == nil)
    }

    @Test func theReplayOpensOnlyForADraftWithARecording() {
        let (plain, _, plainFolder) = makeStage()
        defer { try? FileManager.default.removeItem(at: plainFolder) }
        plain.choose(.replay)
        #expect(!plain.canReplay)
        #expect(plain.replay == nil)

        var draft = ReviewDraft.sample()
        draft.recording = .sample()
        let (stage, _, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }
        stage.choose(.replay)
        #expect(stage.canReplay)
        #expect(stage.replay != nil)
    }

    @Test func aRecordingOfOneMomentIsNotOfferedAsAReplay() {
        var draft = ReviewDraft.sample()
        draft.recording = .sample(dabs: 1)
        let (stage, _, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(!stage.canReplay)
    }

    @Test func ulangiDuringTheReplayStartsItOver() {
        var draft = ReviewDraft.sample()
        draft.recording = .sample()
        let (stage, _, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }

        stage.choose(.replay)
        let first = stage.replay
        stage.choose(.replay)

        #expect(first != nil)
        #expect(stage.replay != nil)
        #expect(stage.replay !== first)
        stage.stop()
    }

    @Test func theBackArrowAndSimpanWorkWhileTheReplayPlays() async throws {
        var draft = ReviewDraft.sample()
        draft.recording = .sample()
        let (stage, store, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }
        var outcomes: [ReviewOutcome] = []
        stage.onFinish = { outcomes.append($0) }

        stage.choose(.replay)
        stage.choose(.save)
        await waitForOutcome(stage)

        #expect(stage.replay == nil)
        #expect(outcomes == [.saved(draft.id)])
        #expect(try await store.paintings().map(\.id) == [draft.id])

        let (other, _, otherFolder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: otherFolder) }
        var otherOutcomes: [ReviewOutcome] = []
        other.onFinish = { otherOutcomes.append($0) }
        other.choose(.replay)
        other.choose(.again)
        #expect(other.replay == nil)
        #expect(otherOutcomes == [.again])
    }

    @Test func theProcessPlaysByItselfTheFirstTimeThePageOpensAndOnlyThen() {
        var draft = ReviewDraft.sample()
        draft.recording = .sample()
        let (stage, _, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }

        stage.start()
        #expect(stage.replay != nil)

        stage.replay?.finish()
        #expect(stage.replay == nil)
        stage.start()
        #expect(stage.replay == nil)
        stage.stop()
    }

    @Test func aPaintingWithNoRecordingOpensStraightOnTheSheet() {
        let (stage, _, folder) = makeStage()
        defer { try? FileManager.default.removeItem(at: folder) }
        stage.start()
        #expect(stage.replay == nil)
        stage.stop()
    }

    @Test func leavingThePageStopsTheReplay() {
        var draft = ReviewDraft.sample()
        draft.recording = .sample()
        let (stage, _, folder) = makeStage(draft: draft)
        defer { try? FileManager.default.removeItem(at: folder) }
        stage.choose(.replay)
        stage.stop()
        #expect(stage.replay == nil)
    }
}
