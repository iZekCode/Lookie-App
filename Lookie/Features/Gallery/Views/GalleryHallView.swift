//
//  GalleryHallView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The 3D treehouse gallery: swipe or use the arrows to walk past the paintings, touch the middle to open one. Camera hands work too: swipe an open palm to walk, rest it on "Buka", or hold a fist over the painting.
struct GalleryHallView: View {
    let router: AppRouter
    let camera: CameraStage
    let justHung: Bool

    @State private var stage: GalleryStage
    @State private var hall: GalleryHall?
    @State private var index: Int
    @State private var viewSize = CGSize.zero
    @State private var openFrame = CGRect.zero

    private static let space = "hall"
    private static let openID = "open"

    init(router: AppRouter, repository: any GalleryRepository, camera: CameraStage, start: Int, justHung: Bool) {
        self.router = router
        self.camera = camera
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
        .coordinateSpace(.named(Self.space))
        .onGeometryChange(for: CGSize.self) { $0.size } action: {
            viewSize = $0
            updateTargets()
        }
        .environment(\.locale, Locale(identifier: "id_ID"))
        .animation(.easeInOut(duration: 0.2), value: stage.removal.isAsking)
        .task { await open() }
        .onChange(of: stage.paintings.count) { old, new in
            guard new < old else { return }
            index = GalleryOrder.indexAfterRemoving(at: index, countBefore: old) ?? 0
            rehang()
            updateTargets()
        }
        .onChange(of: stage.removal.isAsking) { _, _ in updateTargets() }
        .onDisappear {
            if let hall { camera.hands.stopListening(owner: hall) }
            hall?.onSwipe = nil
            hall?.onPress = nil
            hall?.stop()
        }
    }

    private func scene(_ hall: GalleryHall) -> some View {
        GeometryReader { proxy in
            ZStack {
                SceneView(scene: hall.scene, pointOfView: hall.cameraNode, options: [.rendersContinuously],
                          antialiasingMode: .multisampling4X)
                ForEach(hall.cursors) { cursor in
                    HandCursor(fist: cursor.fist, slot: cursor.slot)
                        .scaleEffect(0.6)
                        .opacity(0.8)
                        .position(x: CGFloat(cursor.position.x) * proxy.size.width,
                                  y: CGFloat(cursor.position.y) * proxy.size.height)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                if let progress = hall.fistProgress {
                    HoldRing(progress: progress)
                        .accessibilityHidden(true)
                        .scaleEffect(1.8)
                        .position(x: hall.paintingFrame.midX * proxy.size.width,
                                  y: hall.paintingFrame.midY * proxy.size.height)
                }
            }
            .onAppear { hall.layout(size: proxy.size) }
            .onChange(of: proxy.size) { _, size in hall.layout(size: size) }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 30).onEnded { drag in
            if drag.translation.width < -60 { step(1) } else if drag.translation.width > 60 { step(-1) }
        })
        .onTapGesture { openCurrent() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lukisan")
        .accessibilityValue(paintingValue)
        .accessibilityHint("Ketuk dua kali untuk membuka. Usap ke atas atau ke bawah untuk memilih lukisan lain.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: step(1)
            case .decrement: step(-1)
            @unknown default: break
            }
        }
        .accessibilityAction { openCurrent() }
    }

    private var paintingValue: Text {
        guard let current else { return Text("") }
        let date = current.paintedAt.formatted(.dateTime.day().month(.wide))
        return Text("\(index + 1) dari \(stage.paintings.count), \(date)")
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
                    Color.clear.frame(width: Theme.minTap, height: Theme.minTap)
                    Spacer()
                    VStack(spacing: 10) {
                        DwellButton(title: "Buka", symbol: "eye.fill", tint: Theme.paint, progress: openProgress,
                                    action: openCurrent)
                            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                                openFrame = $0
                                updateTargets()
                            }
                    }
                    Spacer()
                    Color.clear.frame(width: Theme.minTap, height: Theme.minTap)
                }
            }
            HStack {
                GalleryRoundButton(symbol: "chevron.left", tint: Theme.report, label: "Sebelumnya") { step(-1) }
                    .opacity(index > 0 ? 1 : 0)
                    .accessibilityHidden(index <= 0)
                Spacer()
                GalleryRoundButton(symbol: "chevron.right", tint: Theme.report, label: "Berikutnya") { step(1) }
                    .opacity(index < stage.paintings.count - 1 ? 1 : 0)
                    .accessibilityHidden(index >= stage.paintings.count - 1)
            }
        }
        .padding(20)
    }

    private var openProgress: Double {
        hall?.dwell?.id == Self.openID ? hall?.dwell?.progress ?? 0 : 0
    }


    private var titleCapsule: some View {
        VStack(spacing: 2) {
            Text("Galeri")
                .scaledFont(size: 34, weight: .black, design: .rounded)
            if let current {
                Text("\(current.paintedAt.formatted(.dateTime.day().month(.abbreviated)))"
                     + (stage.paintings.count > 1 ? " · \(index + 1)/\(stage.paintings.count)" : ""))
                    .scaledFont(size: 20, weight: .bold, design: .rounded)
                    .foregroundStyle(Theme.ink.opacity(0.7))
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 28)
        .padding(.vertical, 10)
        .background(.white.opacity(0.88), in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var emptyState: some View {
        VStack(spacing: 24) {
            Text("Belum ada lukisan")
                .scaledFont(size: 36, weight: .black, design: .rounded)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            BigButton(title: "Mulai menggambar", symbol: "paintbrush.pointed.fill", tint: Theme.paint) {
                router.go(Flow.paint)
            }
            BigButton(title: "Beranda", symbol: "house.fill", tint: Theme.report, action: router.home)
        }
        .padding(36)
        .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous))
    }

    // MARK: Actions

    private func open() async {
        await stage.load()
        guard !Task.isCancelled else { return }
        let hall = self.hall ?? GalleryHall(thumbnails: stage.thumbnails)
        self.hall = hall
        index = min(index, max(stage.paintings.count - 1, 0))
        rehang()
        if justHung { hall.cheer() }
        hall.onSwipe = { if !stage.removal.isAsking { step($0 == .next ? 1 : -1) } }
        hall.onPress = { id in
            if id == Self.openID || id == GalleryHall.paintingID { openCurrent() }
        }
        updateTargets()
        camera.hands.listen(owner: hall) { [hall] frame in hall.ingest(frame) }
        camera.start()
        hall.start()
    }

    // The "Buka" button in view UV, so a camera hand can rest on it; none while a question is open.
    private func updateTargets() {
        guard let hall else { return }
        guard current != nil, !stage.removal.isAsking, viewSize.width > 0, viewSize.height > 0, !openFrame.isEmpty else {
            hall.targets = []
            return
        }
        hall.targets = [HoverTarget(id: Self.openID,
                                    frame: CGRect(x: openFrame.minX / viewSize.width, y: openFrame.minY / viewSize.height,
                                                  width: openFrame.width / viewSize.width,
                                                  height: openFrame.height / viewSize.height))]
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
        updateTargets()
    }

    private func openCurrent() {
        guard let current, !stage.removal.isAsking else { return }
        router.go(Flow.open(current.id, from: .gallery3D(index: index)))
    }
}
