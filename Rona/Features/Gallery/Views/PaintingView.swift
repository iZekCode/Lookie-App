//
//  PaintingView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// One painting full size, with a big back button to where the child came from and a bin that asks before removing it.
struct PaintingView: View {
    let router: AppRouter
    let origin: ViewOrigin

    @State private var stage: PaintingStage

    init(router: AppRouter, repository: any GalleryRepository, recordings: (any PaintingRecordingStore)? = nil,
         id: Painting.ID, origin: ViewOrigin) {
        self.router = router
        self.origin = origin
        _stage = State(initialValue: PaintingStage(id: id, repository: repository, recordings: recordings))
    }

    var body: some View {
        ZStack {
            PageBackground()
            picture
            VStack {
                HStack {
                    GalleryRoundButton(symbol: "chevron.backward", tint: Theme.report, label: "Kembali") {
                        router.go(Flow.closed(origin))
                    }
                    Spacer()
                    if stage.page.picture != .loading {
                        GalleryRoundButton(symbol: "trash.fill", tint: .red, label: "Hapus lukisan", action: stage.askToRemove)
                            .disabled(stage.page.isBusy)
                    }
                }
                .overlay {
                    if stage.canReplay {
                        BigButton(title: "Lihat prosesnya", symbol: "play.fill", tint: Theme.report, action: stage.startReplay)
                    }
                }
                Spacer()
                if stage.page.removal == .failed {
                    Text("Belum bisa dihapus. Coba lagi ya!")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                        .background(Theme.sunlight, in: Capsule())
                        .overlay(Capsule().stroke(.white, lineWidth: 3))
                }
            }
            .padding(20)
            if let replay = stage.replay {
                TimelapseView(stage: replay).transition(.opacity)
            }
            if stage.page.isAsking {
                PaintingRemovalCard(stage: stage) {
                    Task {
                        if await stage.confirmRemoval() { router.go(Flow.afterRemoval(origin)) }
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: stage.page.isAsking)
        .animation(.easeInOut(duration: 0.25), value: stage.replay == nil)
        .task { await stage.load() }
        .onDisappear { stage.endReplay() }
    }

    @ViewBuilder private var picture: some View {
        switch stage.page.picture {
        case .loading:
            ProgressView().controlSize(.large)
        case .shown:
            if let image = stage.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(8)
                    .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
                    .padding(.horizontal, 120)
                    .padding(.vertical, 28)
            }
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

// The question before the painting goes away: a big green keep button and a red remove button.
private struct PaintingRemovalCard: View {
    let stage: PaintingStage
    let remove: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
                .onTapGesture { stage.keep() }
            VStack(spacing: 24) {
                Text("Hapus lukisan ini?")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                if let image = stage.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 320, height: 240)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                }
                HStack(spacing: 24) {
                    BigButton(title: "Simpan", symbol: "heart.fill", tint: .green, action: stage.keep)
                    BigButton(title: "Hapus", symbol: "trash.fill", tint: .red, action: remove)
                }
            }
            .padding(36)
            .background(Theme.sunlight, in: RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous).stroke(.white, lineWidth: 4))
        }
    }
}

#Preview(traits: .landscapeLeft) {
    PaintingView(router: AppRouter(), repository: PreviewPainting(), id: UUID(), origin: .gallery2D)
}

// A gallery with no pictures, so the preview shows the calm "cannot open" state.
private struct PreviewPainting: GalleryRepository {
    func paintings() async throws -> [Painting] { [] }
    func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
    func save(_ painting: Painting, png: Data) async throws {}
    func delete(id: Painting.ID) async throws {}
}
