//
//  ReviewHost.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Finds the unsaved painting for the review page and sends the child on when they choose; `dropDraft` runs once the painting is in the gallery or thrown away; "Hapus" asks on the glass yes or no panel before throwing it away. With no painting it offers home.
struct ReviewHost: View {
    let router: AppRouter
    let draftID: UUID
    let clock: RoomClock
    let loader: GalleryRoomLoader
    var sync: SyncEngine?
    let effectsVolume: Float
    let dropDraft: @MainActor @Sendable () -> Void

    @State private var relay: HandFrameRelay
    @State private var audio: GrooveEngine
    @State private var stage: ReviewStage?
    @State private var confirmingDiscard = false

    init(router: AppRouter, draftID: UUID, clock: RoomClock, loader: GalleryRoomLoader, sync: SyncEngine? = nil, relay: HandFrameRelay = HandFrameRelay(),
         audio: GrooveEngine = GrooveEngine(), effectsVolume: Float = 1, dropDraft: @escaping @MainActor @Sendable () -> Void = {}) {
        self.router = router
        self.draftID = draftID
        self.clock = clock
        self.loader = loader
        self.sync = sync
        self.effectsVolume = effectsVolume
        self.dropDraft = dropDraft
        _relay = State(initialValue: relay)
        _audio = State(initialValue: audio)
    }

    var body: some View {
        Group {
            if let stage {
                ReviewView(stage: stage, relay: relay, audio: audio, clock: clock, loader: loader) { confirmingDiscard = true }
                    .glassDialog("Hapus lukisan ini?", isPresented: $confirmingDiscard) { stage.choose(.discard) }
            } else {
                ZStack {
                    PageBackground()
                    GlassButton(title: "Beranda", width: 280, action: router.home)
                }
            }
        }
        .onAppear {
            audio.setVolume(effectsVolume)
            if stage == nil { stage = makeStage() }
        }
    }

    private func makeStage() -> ReviewStage? {
        guard let draft = ReviewDraftShelf.shared.draft(for: draftID) else { return nil }
        let store = AppServices.shared.localStore
        let sync = sync
        let reminder = AppServices.shared.reminder
        let dropDraft = dropDraft
        let saver = ReviewSaver(gallery: store, stats: store, layers: store,
                            afterSave: {
                                dropDraft()
                                await reminder.refresh()
                                await sync?.run()
                            })
        let stage = ReviewStage(draft: draft, saver: saver, audio: audio)
        let router = router
        stage.onFinish = { outcome in
            ReviewDraftShelf.shared.remove(draft.id)
            if outcome == .discarded { dropDraft() }
            router.go(Flow.afterReview(outcome, templateID: draft.templateID))
        }
        return stage
    }
}
