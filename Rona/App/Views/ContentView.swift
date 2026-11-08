//
//  ContentView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

struct ContentView: View {
    let auth: AuthStage
    var sync: SyncEngine?

    @State private var router = AppRouter()
    @State private var consent = ConsentStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if consent.needsConsent {
                ConsentView(consent: consent)
            } else {
                page
            }
        }
        .immersive()
        .task(id: consent.agreement) { await auth.start(agreement: consent.agreement) }
        .task(id: auth.isReady) {
            guard auth.isReady, let sync else { return }
            await sync.enable()
            await sync.run()
        }
        .onChange(of: router.route) { _, route in
            if !route.usesCamera { AppServices.shared.camera.stop() }
        }
        .onChange(of: auth.accountsDeleted) { _, _ in consent.reset() }
        .onChange(of: scenePhase) { _, phase in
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
            HomeView(router: router, auth: auth).transition(.opacity)
        case .gallery3D(let start, let justHung):
            GalleryHallView(router: router, repository: AppServices.shared.localStore, start: start, justHung: justHung)
                .transition(.opacity)
        case .gallery2D:
            GalleryGridView(router: router, repository: AppServices.shared.localStore).transition(.opacity)
        case .templates:
            TemplatePickerView(router: router, quests: AppServices.shared.quests).transition(.opacity)
        case .instruction(let templateID):
            GetReadyView(router: router, camera: AppServices.shared.camera, templateID: templateID)
                .transition(.opacity)
        case .canvas(let templateID):
            CanvasView(router: router, camera: AppServices.shared.camera, templateID: templateID).transition(.opacity)
        case .performanceGate:
            PerformanceGateView(router: router).transition(.opacity)
        case .report:
            ReportView(router: router, gallery: AppServices.shared.localStore, stats: AppServices.shared.localStore)
                .transition(.opacity)
        case .review(let draftID):
            ReviewHost(router: router, draftID: draftID, sync: sync, relay: AppServices.shared.camera.hands).transition(.opacity)
        case .viewPainting:
            PlaceholderPage(router: router).transition(.opacity)
        }
    }
}

// Fills in for the page that shows one painting full size, which is not built yet.
private struct PlaceholderPage: View {
    let router: AppRouter

    var body: some View {
        ZStack {
            PageBackground()
            BigButton(title: "Beranda", symbol: "house.fill", tint: Theme.paint, action: router.home)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    ContentView(auth: .preview)
}
