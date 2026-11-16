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
    @Environment(\.scenePhase) private var scenePhase

    // A black screen covers the app on the first launch while the heavy parts (the 3D rooms) load, then fades away.
    var body: some View {
        ZStack {
            content
            if !loaded {
                Color.black.ignoresSafeArea().transition(.opacity)
            }
        }
        .task {
            await AppServices.shared.launch.finished()
            withAnimation(.easeOut(duration: 0.4)) { loaded = true }
        }
    }

    private var content: some View {
        Group {
            if consent.needsConsent {
                ConsentView(consent: consent)
            } else {
                page
            }
        }
        .immersive()
        .fullScreenCover(isPresented: $router.showsProfile) { ProfileView(auth: auth) }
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
            if !route.isCanvas, !route.isReview { PlaygroundShelf.shared.clear() }
        }
        .onChange(of: auth.accountsDeleted) { _, _ in consent.reset() }
        .onChange(of: scenePhase) { _, phase in
            AppServices.shared.sound.setActive(phase == .active)
            guard phase == .active else { return }
            Task {
                await auth.start(agreement: consent.agreement)
                await sync?.run()
            }
        }
    }

    @ViewBuilder private var page: some View {
        switch router.route {
        case .home:
            HomeView(router: router, roomLoader: AppServices.shared.homeRoom, clock: AppServices.shared.roomClock).transition(.opacity)
        case .gallery3D(let start, let justHung):
            GallerySlidesView(router: router, repository: AppServices.shared.localStore, camera: AppServices.shared.camera,
                              clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom,
                              start: start, justHung: justHung)
                .transition(.opacity)
        case .gallery2D:
            GalleryGridView(router: router, repository: AppServices.shared.localStore).transition(.opacity)
        case .templates:
            TemplatePickerView(router: router, quests: AppServices.shared.quests, library: AppServices.shared.templates,
                               generator: AppServices.shared.templateGenerator, auth: auth,
                               clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom).transition(.opacity)
        case .instruction(let templateID):
            GetReadyView(router: router, camera: AppServices.shared.camera, sound: AppServices.shared.sound,
                         templateID: templateID, clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom)
                .transition(.opacity)
        case .canvas(let templateID):
            CanvasView(router: router, camera: AppServices.shared.camera, sound: AppServices.shared.sound, templateID: templateID,
                       lookup: AppServices.shared.templates.design(id:)).transition(.opacity)
        case .performanceGate:
            PerformanceGateView(router: router).transition(.opacity)
        case .report:
            ReportView(router: router, gallery: AppServices.shared.localStore, stats: AppServices.shared.localStore)
                .transition(.opacity)
        case .review(let draftID):
            ReviewHost(router: router, draftID: draftID, clock: AppServices.shared.roomClock, loader: AppServices.shared.galleryRoom, sync: sync, relay: AppServices.shared.camera.hands).transition(.opacity)
        case .viewPainting(let id, let origin):
            PaintingView(router: router, repository: AppServices.shared.localStore, layers: AppServices.shared.localStore,
                         camera: AppServices.shared.camera, clock: AppServices.shared.roomClock,
                         loader: AppServices.shared.galleryRoom, id: id, origin: origin)
                .id(id)
                .transition(.opacity)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    ContentView(auth: .preview)
}
