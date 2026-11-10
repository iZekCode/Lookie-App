//
//  PaintingView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// One painting like the review page: its process plays first, then it sits on a springy sheet to grab with a fist or a finger; the arrow goes back to where the child came from, "Ulangi" plays it again and "Hapus" beside it asks on the wooden yes or no board before removing it.
struct PaintingView: View {
    let router: AppRouter
    let origin: ViewOrigin
    let camera: CameraStage

    @State private var stage: PaintingStage
    @State private var audio: GrooveEngine

    init(router: AppRouter, repository: any GalleryRepository, layers: (any PaintingLayerStore)? = nil,
         recordings: (any PaintingRecordingStore)? = nil, camera: CameraStage, id: Painting.ID, origin: ViewOrigin) {
        self.router = router
        self.origin = origin
        self.camera = camera
        let audio = GrooveEngine()
        _audio = State(initialValue: audio)
        _stage = State(initialValue: PaintingStage(id: id, repository: repository, layers: layers, recordings: recordings,
                                                   audio: audio))
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                content
                if stage.review != nil, stage.page.removal == .failed {
                    Text("Belum bisa dihapus. Coba lagi ya!")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.9), in: Capsule())
                        .padding(.bottom, 150 * scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                if stage.page.isAsking {
                    SignDialog(title: "Hapus lukisan ini?", confirm: {
                        Task {
                            if await stage.confirmRemoval() { router.go(Flow.afterRemoval(origin)) }
                        }
                    }, cancel: stage.keep)
                    .transition(.opacity)
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.2), value: stage.page.isAsking)
        .task {
            stage.onLeave = { [router, origin] in router.go(Flow.closed(origin)) }
            camera.start()
            await stage.load()
        }
    }

    @ViewBuilder private var content: some View {
        if let review = stage.review {
            ReviewView(stage: review, relay: camera.hands, audio: audio,
                       replacesSave: .init(title: "Hapus", isDisabled: stage.page.isBusy, action: stage.askToRemove))
        } else {
            ZStack {
                PageBackground()
                switch stage.page.picture {
                case .loading, .shown:
                    ProgressView().controlSize(.large)
                case .missing:
                    VStack(spacing: 24) {
                        Image(systemName: "photo")
                            .font(.system(size: 90))
                            .foregroundStyle(Theme.ink.opacity(0.35))
                        Text("Lukisan ini belum bisa dibuka")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        BigButton(title: "Kembali", symbol: "chevron.backward", tint: Theme.report) {
                            router.go(Flow.closed(origin))
                        }
                    }
                }
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    PaintingView(router: AppRouter(), repository: PreviewPainting(), camera: AppServices.shared.camera, id: UUID(),
                 origin: .gallery2D)
}

// A gallery with no pictures, so the preview shows the calm "cannot open" state.
private struct PreviewPainting: GalleryRepository {
    func paintings() async throws -> [Painting] { [] }
    func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
    func save(_ painting: Painting, png: Data) async throws {}
    func delete(id: Painting.ID) async throws {}
}
