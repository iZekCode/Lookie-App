//
//  GalleryHallView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The 3D treehouse gallery: swipe or use the arrows to walk past the paintings, touch the middle to open one.
struct GalleryHallView: View {
    let router: AppRouter
    let justHung: Bool

    @State private var stage: GalleryStage
    @State private var hall: GalleryHall?
    @State private var index: Int

    init(router: AppRouter, repository: any GalleryRepository, start: Int, justHung: Bool) {
        self.router = router
        self.justHung = justHung
        _stage = State(initialValue: GalleryStage(repository: repository))
        _index = State(initialValue: max(start, 0))
    }

    private var current: Painting? {
        stage.paintings.indices.contains(index) ? stage.paintings[index] : nil
    }

    var body: some View {
        ZStack {
            if let hall {
                scene(hall)
            } else {
                PageBackground()
                ProgressView().controlSize(.large)
            }
            if stage.isLoaded {
                if stage.paintings.isEmpty {
                    emptyState
                } else {
                    controls
                }
            }
            if stage.removal.isAsking {
                RemovalCard(stage: stage).transition(.opacity)
            }
        }
        .environment(\.locale, Locale(identifier: "id_ID"))
        .animation(.easeInOut(duration: 0.2), value: stage.removal.isAsking)
        .task { await open() }
        .onChange(of: stage.paintings.count) { old, new in
            guard new < old else { return }
            index = GalleryOrder.indexAfterRemoving(at: index, countBefore: old) ?? 0
            rehang()
        }
        .onDisappear { hall?.stop() }
    }

    private func scene(_ hall: GalleryHall) -> some View {
        GeometryReader { proxy in
            SceneView(scene: hall.scene, pointOfView: hall.cameraNode, options: [.rendersContinuously],
                      antialiasingMode: .multisampling4X)
                .onAppear { hall.layout(size: proxy.size) }
                .onChange(of: proxy.size) { _, size in hall.layout(size: size) }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 30).onEnded { drag in
            if drag.translation.width < -60 { step(1) } else if drag.translation.width > 60 { step(-1) }
        })
        .onTapGesture { openCurrent() }
    }

    private var controls: some View {
        ZStack {
            VStack {
                HStack(alignment: .top) {
                    GalleryRoundButton(symbol: "house.fill", tint: Theme.report, label: "Beranda", action: router.home)
                    Spacer()
                    titleCapsule
                    Spacer()
                    GalleryRoundButton(symbol: "trash.fill", tint: .red, label: "Hapus lukisan") {
                        if let current { stage.ask(about: current.id) }
                    }
                }
                Spacer()
                HStack(alignment: .bottom) {
                    GalleryRoundButton(symbol: "square.grid.2x2.fill", tint: Theme.gallery, label: "Semua lukisan") {
                        router.go(.gallery2D)
                    }
                    Spacer()
                    BigButton(title: "Buka", symbol: "eye.fill", tint: Theme.paint, action: openCurrent)
                    Spacer()
                    Color.clear.frame(width: Theme.minTap, height: Theme.minTap)
                }
            }
            HStack {
                GalleryRoundButton(symbol: "chevron.left", tint: Theme.report, label: "Sebelumnya") { step(-1) }
                    .opacity(index > 0 ? 1 : 0)
                Spacer()
                GalleryRoundButton(symbol: "chevron.right", tint: Theme.report, label: "Berikutnya") { step(1) }
                    .opacity(index < stage.paintings.count - 1 ? 1 : 0)
            }
        }
        .padding(20)
    }

    private var titleCapsule: some View {
        VStack(spacing: 2) {
            Text("Galeri")
                .font(.system(size: 34, weight: .black, design: .rounded))
            if let current {
                Text("\(current.paintedAt.formatted(.dateTime.day().month(.abbreviated)))"
                     + (stage.paintings.count > 1 ? " · \(index + 1)/\(stage.paintings.count)" : ""))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.7))
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 28)
        .padding(.vertical, 10)
        .background(.white.opacity(0.88), in: Capsule())
    }

    private var emptyState: some View {
        VStack(spacing: 24) {
            Text("Belum ada lukisan")
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
            BigButton(title: "Mulai menggambar", symbol: "paintbrush.pointed.fill", tint: Theme.paint) {
                router.go(.modePicker)
            }
            BigButton(title: "Beranda", symbol: "house.fill", tint: Theme.report, action: router.home)
        }
        .padding(36)
        .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous))
    }

    // MARK: Actions

    private func open() async {
        await stage.load()
        let hall = self.hall ?? GalleryHall(thumbnails: stage.thumbnails)
        self.hall = hall
        index = min(index, max(stage.paintings.count - 1, 0))
        rehang()
        if justHung { hall.cheer() }
        hall.start()
    }

    private func rehang() {
        hall?.hang(stage.paintings.map(\.id))
        hall?.focus(index, animated: false)
    }

    private func step(_ delta: Int) {
        let next = GalleryOrder.stepped(from: index, by: delta, count: stage.paintings.count)
        guard next != index else { return }
        index = next
        hall?.focus(next)
    }

    private func openCurrent() {
        guard let current, !stage.removal.isAsking else { return }
        router.go(.viewPainting(id: current.id, origin: .gallery3D(index: index)))
    }
}
