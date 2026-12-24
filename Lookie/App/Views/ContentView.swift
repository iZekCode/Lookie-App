//
//  ContentView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

struct ContentView: View {
    let auth: AuthStage
    var sync: SyncEngine?

    @State private var router = AppRouter()
    @State private var consent = ConsentStore()
    @State private var loaded = false
    @State private var canvas: CanvasSession?
    @State private var resuming: OpenedCanvasDraft?
    @State private var opening = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            RoomDisplayView(display: .shared)
            content
            LoadingView()
                .opacity(loaded ? 0 : 1)
                .allowsHitTesting(!loaded)
                .accessibilityHidden(loaded)
                .animation(.easeOut(duration: 0.6), value: loaded)
        }
        .task {
            await AppServices.shared.launch.finished()
            loaded = true
            await AppServices.shared.reminder.askOnce()
        }
    }

    private var content: some View {
        Group {
            if consent.needsConsent {
                ConsentView(consent: consent, clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom)
            } else {
                page.opacity(router.showsProfile ? 0 : 1)
            }
        }
        .immersive()
        .fullScreenCover(isPresented: $router.showsProfile) { ProfileView(auth: auth, clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom)
            .presentationBackground(.clear) }
        .environment(\.onButtonPress) { AppServices.shared.sound.tap() }
        .onChange(of: consent.needsConsent ? nil : router.route.music, initial: true) { _, track in
            AppServices.shared.sound.playMusic(track)
        }
        .task(id: consent.agreement) { await auth.start(agreement: consent.agreement) }
        .task(id: auth.isReady) {
            guard auth.isReady, let sync else { return }
            await sync.enable()
            await sync.run()
        }
        .onChange(of: router.route) { _, route in
            if !route.usesCamera { AppServices.shared.camera.stop() }
        }
        .onChange(of: router.route, initial: true) { old, route in keepCanvas(from: old, to: route) }
        .onChange(of: auth.accountsDeleted) { _, _ in consent.reset() }
        .onChange(of: scenePhase) { _, phase in
            AppServices.shared.sound.setActive(phase == .active)
            guard phase == .active else { return }
            Task { await AppServices.shared.reminder.refresh() }
            Task {
                await auth.start(agreement: consent.agreement)
                await sync?.run()
            }
        }
    }

    @ViewBuilder private var page: some View {
        switch router.route {
        case .home:
            HomeView(router: router, roomLoader: AppServices.shared.homeRoom, clock: AppServices.shared.roomClock,
                     settings: AppServices.shared.settings, hasDraft: drafts.hasDraft, carryOn: carryOn, dropDraft: { drafts.discard() })
                .transition(.opacity)
        case .gallery3D(let start, let justHung):
            GallerySlidesView(router: router, repository: AppServices.shared.localStore, camera: AppServices.shared.camera,
                              clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom,
                              start: start, justHung: justHung)
                .transition(.opacity)
        case .templates:
            TemplatePickerView(router: router, quests: AppServices.shared.quests, library: AppServices.shared.templates,
                               generator: AppServices.shared.templateGenerator, auth: auth,
                               clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom).transition(.opacity)
        case .instruction(let templateID):
            GetReadyView(router: router, camera: AppServices.shared.camera, sound: AppServices.shared.sound,
                         templateID: templateID, clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom,
                         voiceVolume: AppServices.shared.settings.values.voiceVolume)
                .transition(.opacity)
        case .canvas, .review:
            canvasAndReview.transition(.opacity)
        case .report:
            ReportView(router: router, gallery: AppServices.shared.localStore, stats: AppServices.shared.localStore)
                .transition(.opacity)
        case .viewPainting(let id, let origin):
            PaintingView(router: router, repository: AppServices.shared.localStore, layers: AppServices.shared.localStore,
                         camera: AppServices.shared.camera, clock: AppServices.shared.roomClock,
                         loader: AppServices.shared.galleryRoom, id: id, origin: origin,
                         effectsVolume: AppServices.shared.settings.values.effectsVolume)
                .id(id)
                .transition(.opacity)
        }
    }

    // The painting page and the review page share one place, so the painting page stays (hidden) under the review page and comes back with the same 3D view.
    private var canvasAndReview: some View {
        ZStack {
            if let canvas {
                CanvasView(router: router, camera: AppServices.shared.camera, playground: canvas.playground,
                           covered: router.route.isReview)
                    .id(canvas.id)
            }
            if case .review(let draftID) = router.route {
                ReviewHost(router: router, draftID: draftID, clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom,
                           sync: sync, relay: AppServices.shared.camera.hands,
                           effectsVolume: AppServices.shared.settings.values.effectsVolume,
                           dropDraft: { canvas?.playground.dropDraft() })
                    .transition(.opacity)
            }
        }
    }

    private var drafts: CanvasDraftShelf { AppServices.shared.drafts }

    // Reads the unfinished painting and goes straight to the canvas with it; one that cannot be read is gone, and the child stays on Home. A copy saved by the break reminder and then deleted from the gallery stays deleted: the painting goes on under a new id, because a delete always wins in the backup.
    private func carryOn() {
        guard !opening else { return }
        opening = true
        Task {
            defer { opening = false }
            guard var opened = await drafts.open() else { return }
            let saved = (try? await AppServices.shared.localStore.allPaintings()) ?? []
            opened.draft.id = CanvasDraft.freshID(opened.draft.id, saved: saved)
            guard router.route == .home, !router.showsProfile, drafts.hasDraft else { return }
            AppServices.shared.settings.revert()
            resuming = opened
            router.go(Flow.resumed(templateID: opened.draft.templateID))
        }
    }

    // A new painting starts when the painting page opens from anywhere but the review page; the one in progress is kept while the review page is up.
    private func keepCanvas(from old: Route, to route: Route) {
        switch route {
        case .canvas(let templateID):
            if old.isReview, let canvas, canvas.templateID == templateID { return }
            canvas = CanvasSession(templateID: templateID, playground: Playground(
                templateID: templateID, sound: AppServices.shared.sound, settings: AppServices.shared.settings,
                lookup: AppServices.shared.templates.design(id:),
                drafts: drafts, resuming: resuming))
            resuming = nil
        case .review:
            break
        default:
            canvas = nil
        }
    }
}

// The painting in progress while the painting and review pages are up.
private struct CanvasSession {
    let id = UUID()
    let templateID: String?
    let playground: Playground
}

#Preview(traits: .landscapeLeft) {
    ContentView(auth: .preview)
}
