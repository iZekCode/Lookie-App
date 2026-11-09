//
//  GallerySlidesView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The gallery as one long wall of slides: swipe or use the arrows and the wall slides sideways without a break; touch a frame to open it. Camera hands work too: swipe an open palm to slide, rest it on an arrow, or hold a fist over a frame. Sizes follow the Figma wall, 1561 points wide.
struct GallerySlidesView: View {
    let router: AppRouter
    let camera: CameraStage
    let start: Int

    @State private var stage: GalleryStage
    @State private var hands = GalleryHandStage()
    @State private var page: Int?
    @State private var cheering: Bool
    @State private var viewSize = CGSize.zero
    @State private var previousFrame = CGRect.zero
    @State private var nextFrame = CGRect.zero
    @State private var settled = true
    @State private var settling: Task<Void, Never>?

    private static let space = "wall"
    private static let previousID = "previous"
    private static let nextID = "next"
    private static let framePrefix = "frame-"

    init(router: AppRouter, repository: any GalleryRepository, camera: CameraStage, start: Int, justHung: Bool) {
        self.router = router
        self.camera = camera
        self.start = start
        _stage = State(initialValue: GalleryStage(repository: repository))
        _cheering = State(initialValue: justHung)
    }

    private var slides: GallerySlides { GallerySlides(paintingCount: stage.paintings.count) }

    private var current: Int { min(page ?? 0, slides.slideCount - 1) }

    private var hasPrevious: Bool { current > 0 }

    private var hasNext: Bool { current < slides.slideCount - 1 }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / GalleryWall.size.width
            ZStack(alignment: .topLeading) {
                if stage.isLoaded {
                    pager(size: proxy.size, scale: scale)
                    if stage.paintings.isEmpty { emptySign(scale: scale, size: proxy.size) }
                    arrows(scale: scale, size: proxy.size)
                    if camera.status.isRunning { handHint.position(x: proxy.size.width - 190 * scale, y: 975 * scale) }
                    handOverlay(scale: scale, size: proxy.size)
                } else {
                    Color.black.opacity(0.2)
                    ProgressView().controlSize(.large).frame(width: proxy.size.width, height: proxy.size.height)
                }
                SignButton(title: "← Home", width: 298 * scale, action: router.home)
                    .offset(x: 36 * scale, y: 915 * scale)
                if stage.removal.isAsking {
                    RemovalCard(stage: stage).transition(.opacity)
                }
            }
            .coordinateSpace(.named(Self.space))
            .onChange(of: proxy.size, initial: true) { _, size in
                viewSize = size
                updateTargets(scale: size.width / GalleryWall.size.width)
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.2), value: stage.removal.isAsking)
        .task { await open() }
        .onChange(of: stage.paintings.count) { _, _ in
            if let page, page >= slides.slideCount { self.page = slides.slideCount - 1 }
            updateTargets()
        }
        .onChange(of: page) { _, _ in
            settled = false
            updateTargets()
            settling?.cancel()
            settling = Task {
                try? await Task.sleep(for: .milliseconds(700))
                guard !Task.isCancelled else { return }
                settled = true
                updateTargets()
            }
        }
        .onChange(of: stage.removal.isAsking) { _, _ in updateTargets() }
        .onDisappear {
            settling?.cancel()
            camera.hands.stopListening(owner: hands)
            hands.onSwipe = nil
            hands.onPress = nil
            hands.stop()
        }
    }

    // MARK: The wall

    private func pager(size: CGSize, scale: CGFloat) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(0..<slides.slideCount, id: \.self) { index in
                    slide(index, size: size, scale: scale)
                        .frame(width: size.width, height: size.height)
                        .id(index)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .ignoresSafeArea()
    }

    private func slide(_ index: Int, size: CGSize, scale: CGFloat) -> some View {
        let range = slides.paintings(on: index)
        let spots = GalleryWall.slots(onSlide: index)
        return ZStack(alignment: .topLeading) {
            Image(index == 0 ? "gallerySlide1" : "galleryWall")
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()
            ForEach(Array(range), id: \.self) { place in
                let painting = stage.paintings[place]
                let spot = spots[place - range.lowerBound]
                GalleryFrameView(painting: painting, slot: spot, scale: scale, thumbnails: stage.thumbnails,
                                 open: { openPainting(at: place) },
                                 remove: { stage.ask(about: painting.id) })
                    .scaleEffect(place == 0 && cheering ? 1.18 : 1)
                    .position(x: spot.center.x * scale, y: spot.center.y * scale)
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func emptySign(scale: CGFloat, size: CGSize) -> some View {
        SignButton(title: "Mulai", width: 371 * scale) { router.go(Flow.paint) }
            .position(x: size.width / 2, y: size.height * 0.45)
    }

    // MARK: Arrows and hands

    private func arrows(scale: CGFloat, size: CGSize) -> some View {
        let side = max(100 * scale, Theme.minTap)
        return HStack(spacing: 24 * scale) {
            BackCircleButton(size: side, symbol: "chevron.left", label: "Sebelumnya") { go(-1) }
                .overlay { ring(for: Self.previousID) }
                .opacity(hasPrevious ? 1 : 0)
                .disabled(!hasPrevious)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    previousFrame = $0
                    updateTargets()
                }
            dots(scale: scale)
            BackCircleButton(size: side, symbol: "chevron.right", label: "Berikutnya") { go(1) }
                .overlay { ring(for: Self.nextID) }
                .opacity(hasNext ? 1 : 0)
                .disabled(!hasNext)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    nextFrame = $0
                    updateTargets()
                }
        }
        .position(x: size.width / 2, y: 975 * scale)
    }

    @ViewBuilder private func ring(for id: String) -> some View {
        if hands.dwell?.id == id, let progress = hands.dwell?.progress, progress > 0 {
            HoldRing(progress: progress).scaleEffect(1.6)
        }
    }

    private func dots(scale: CGFloat) -> some View {
        HStack(spacing: 10 * scale) {
            ForEach(0..<slides.slideCount, id: \.self) { index in
                Circle()
                    .fill(.white.opacity(index == current ? 1 : 0.4))
                    .frame(width: 16 * scale, height: 16 * scale)
            }
        }
        .frame(minWidth: 120 * scale)
        .accessibilityHidden(true)
    }

    private func handOverlay(scale: CGFloat, size: CGSize) -> some View {
        ZStack {
            ForEach(hands.cursors) { cursor in
                HandCursor(fist: cursor.fist)
                    .scaleEffect(0.6)
                    .opacity(0.8)
                    .position(x: CGFloat(cursor.position.x) * size.width, y: CGFloat(cursor.position.y) * size.height)
            }
            if let hold = hands.fistHold, let place = place(of: hold.id), let rect = frameRect(place: place, scale: scale) {
                HoldRing(progress: hold.progress)
                    .scaleEffect(1.8)
                    .position(x: rect.midX, y: rect.midY)
            }
        }
        .allowsHitTesting(false)
    }

    private var handHint: some View {
        HStack(spacing: 8) {
            Text("🖐️").font(.system(size: 26))
            Image(systemName: "arrow.left.arrow.right").font(.system(size: 20, weight: .bold))
            Text("✊").font(.system(size: 26))
            Image(systemName: "eye.fill").font(.system(size: 20, weight: .bold))
        }
        .foregroundStyle(Theme.ink.opacity(0.7))
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(.white.opacity(0.88), in: Capsule())
        .accessibilityLabel("Gesek telapak tangan untuk menggeser. Tahan kepalan di lukisan untuk membuka.")
    }

    // MARK: Actions

    private func open() async {
        await stage.load()
        guard !Task.isCancelled else { return }
        page = slides.slide(containing: max(start, 0))
        hands.onSwipe = { if !stage.removal.isAsking { go($0 == .next ? 1 : -1) } }
        hands.onPress = { id in
            guard !stage.removal.isAsking else { return }
            switch id {
            case Self.previousID: go(-1)
            case Self.nextID: go(1)
            default: if let place = place(of: id) { openPainting(at: place) }
            }
        }
        updateTargets()
        camera.hands.listen(owner: hands) { [hands] frame in hands.ingest(frame) }
        camera.start()
        hands.start()
        try? await Task.sleep(for: .milliseconds(350))
        withAnimation(.spring(response: 0.5, dampingFraction: 0.45)) { cheering = false }
    }

    private func go(_ steps: Int) {
        let next = slides.stepped(from: current, by: steps)
        guard next != current else { return }
        withAnimation(.easeInOut(duration: 0.45)) { page = next }
    }

    private func openPainting(at place: Int) {
        guard stage.paintings.indices.contains(place), !stage.removal.isAsking else { return }
        router.go(Flow.open(stage.paintings[place].id, from: .gallery3D(index: place)))
    }

    // MARK: Hand targets, in view UV

    private func place(of id: String) -> Int? {
        id.hasPrefix(Self.framePrefix) ? Int(id.dropFirst(Self.framePrefix.count)) : nil
    }

    // The box a frame fills on screen, ignoring its small tilt; only frames of the slide in view.
    private func frameRect(place: Int, scale: CGFloat) -> CGRect? {
        let range = slides.paintings(on: current)
        guard range.contains(place) else { return nil }
        let spot = GalleryWall.slots(onSlide: current)[place - range.lowerBound]
        let width = spot.width * scale
        let height = width * GalleryWall.frameAspect
        return CGRect(x: spot.center.x * scale - width / 2, y: spot.center.y * scale - height / 2, width: width, height: height)
    }

    private func updateTargets(scale: CGFloat? = nil) {
        guard viewSize.width > 0, viewSize.height > 0 else { return }
        let scale = scale ?? viewSize.width / GalleryWall.size.width
        func uv(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX / viewSize.width, y: rect.minY / viewSize.height,
                   width: rect.width / viewSize.width, height: rect.height / viewSize.height)
        }
        let asking = stage.removal.isAsking
        var buttons: [HoverTarget] = []
        if !asking, hasPrevious, !previousFrame.isEmpty { buttons.append(HoverTarget(id: Self.previousID, frame: uv(previousFrame))) }
        if !asking, hasNext, !nextFrame.isEmpty { buttons.append(HoverTarget(id: Self.nextID, frame: uv(nextFrame))) }
        hands.buttons = buttons
        hands.frames = asking || !settled ? [] : slides.paintings(on: current).compactMap { place in
            frameRect(place: place, scale: scale).map { HoverTarget(id: Self.framePrefix + String(place), frame: uv($0)) }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    GallerySlidesView(router: AppRouter(), repository: PreviewWall(), camera: AppServices.shared.camera, start: 0, justHung: false)
}

// Seven made-up paintings so the preview has two slides to slide between.
private struct PreviewWall: GalleryRepository {
    func paintings() async throws -> [Painting] {
        (0..<7).map { Painting(templateID: $0 % 2 == 0 ? "cat" : nil, paintedAt: Date().addingTimeInterval(Double(-$0) * 3_600)) }
    }
    func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
    func save(_ painting: Painting, png: Data) async throws {}
    func delete(id: Painting.ID) async throws {}
}
