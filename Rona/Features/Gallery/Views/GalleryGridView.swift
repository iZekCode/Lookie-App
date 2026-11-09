//
//  GalleryGridView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Every painting as a grid of pictures, newest first; touch one to open it, or use the bin to remove one.
struct GalleryGridView: View {
    let router: AppRouter

    @State private var stage: GalleryStage
    @State private var removing = false

    init(router: AppRouter, repository: any GalleryRepository) {
        self.router = router
        _stage = State(initialValue: GalleryStage(repository: repository))
    }

    var body: some View {
        ZStack {
            PageBackground()
            VStack(spacing: 16) {
                topBar
                if !stage.isLoaded {
                    Spacer()
                    ProgressView().controlSize(.large)
                    Spacer()
                } else if stage.paintings.isEmpty {
                    emptyState
                } else {
                    grid
                }
            }
            .padding(20)
            if stage.removal.isAsking {
                RemovalCard(stage: stage)
                    .transition(.opacity)
            }
        }
        .environment(\.locale, Locale(identifier: "id_ID"))
        .animation(.easeInOut(duration: 0.2), value: stage.removal.isAsking)
        .task { await stage.load() }
        .onChange(of: stage.paintings.isEmpty) { _, empty in
            if empty { removing = false }
        }
    }

    private var topBar: some View {
        HStack {
            GalleryRoundButton(symbol: "house.fill", tint: Theme.report, label: "Beranda", action: router.home)
            Spacer()
            Text("Galeri")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .foregroundStyle(Theme.titleGradient)
            Spacer()
            GalleryRoundButton(symbol: "building.columns.fill", tint: Theme.gallery, label: "Lorong 3D") {
                router.go(.gallery3D(start: 0, justHung: false))
            }
            .opacity(stage.paintings.isEmpty ? 0 : 1)
            .disabled(stage.paintings.isEmpty)
            GalleryRoundButton(symbol: removing ? "checkmark" : "trash.fill",
                               tint: removing ? .green : .red,
                               label: removing ? "Selesai" : "Hapus lukisan") {
                removing.toggle()
            }
            .opacity(stage.paintings.isEmpty ? 0 : 1)
            .disabled(stage.paintings.isEmpty)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 90))
                .foregroundStyle(Theme.ink.opacity(0.35))
            Text("Belum ada lukisan")
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
            BigButton(title: "Mulai menggambar", symbol: "paintbrush.pointed.fill", tint: Theme.paint) {
                router.go(Flow.paint)
            }
            Spacer()
        }
    }

    private var grid: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(stage.days) { day in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(day.day.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 20)], spacing: 20) {
                            ForEach(day.tiles) { tile in
                                Button {
                                    if removing {
                                        stage.ask(about: tile.id)
                                    } else {
                                        router.go(Flow.open(tile.id, from: .gallery2D))
                                    }
                                } label: {
                                    GalleryTileView(tile: tile, thumbnails: stage.thumbnails, removing: removing)
                                }
                                .buttonStyle(.tapSound)
                                .accessibilityLabel(removing ? LocalizedStringKey("Hapus lukisan") : LocalizedStringKey("Buka lukisan"))
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
        }
    }
}

// A round icon button big enough for small hands.
struct GalleryRoundButton: View {
    let symbol: String
    let tint: Color
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: Theme.minTap, height: Theme.minTap)
                .background(tint.gradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 4))
                .shadow(color: tint.opacity(0.4), radius: 10, y: 5)
                .contentShape(Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }
}

#Preview(traits: .landscapeLeft) {
    GalleryGridView(router: AppRouter(), repository: PreviewGallery())
}

// A few made-up paintings so the preview has something to show.
private struct PreviewGallery: GalleryRepository {
    func paintings() async throws -> [Painting] {
        [Painting(templateID: "cat", paintedAt: Date()), Painting(paintedAt: Date().addingTimeInterval(-86_400))]
    }
    func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
    func save(_ painting: Painting, png: Data) async throws {}
    func delete(id: Painting.ID) async throws {}
}
