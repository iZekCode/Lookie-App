//
//  GallerySlidesView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The gallery as one long wall of slides: swipe or use the signs and the wall slides sideways without a break; touch a frame to open it. Camera hands work too: swipe an open palm to slide, rest it on a sign, or hold a fist over a frame. Positions follow the Figma wall (1561 by 1090) stretched to any iPad.
struct GallerySlidesView: View {
    let router: AppRouter
    let camera: CameraStage
    let start: Int

    @Environment(\.onButtonPress) private var onButtonPress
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
    private static let homeID = "home"
    private static let signMiddle = CGPoint(x: 0, y: 977 + TornSignButton.size.height / 2)
    private static let signMargin: CGFloat = 28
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
            let fit = GalleryWallScale(screen: proxy.size)
            ZStack(alignment: .topLeading) {
                if stage.isLoaded {
                    pager(fit: fit)
                    if stage.paintings.isEmpty { emptySign(fit: fit) }
                    arrows(fit: fit)
                    if camera.status.isRunning { handHint.position(x: proxy.size.width / 2, y: fit.point(Self.signMiddle).y) }
                    handOverlay(fit: fit)
                } else {
                    Color.black.opacity(0.2)
                    ProgressView().controlSize(.large).frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
            .coordinateSpace(.named(Self.space))
            .onChange(of: proxy.size, initial: true) { _, size in
                viewSize = size
                updateTargets()
            }
        }
        .ignoresSafeArea()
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
        .onDisappear {
            settling?.cancel()
            camera.hands.stopListening(owner: hands)
            hands.onSwipe = nil
            hands.onPress = nil
            hands.stop()
        }
    }

    // MARK: The wall

    private func pager(fit: GalleryWallScale) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(0..<slides.slideCount, id: \.self) { index in
                    slide(index, fit: fit)
                        .frame(width: fit.screen.width, height: fit.screen.height)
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

    private func slide(_ index: Int, fit: GalleryWallScale) -> some View {
        let range = slides.paintings(on: index)
        let spots = GalleryWall.slots(onSlide: index)
        let size = fit.screen
        return ZStack(alignment: .topLeading) {
            WallBackdrop(size: size)
            if index == 0 {
                Image("galleryWindow")
                    .resizable()
                    .frame(width: size.width, height: size.height)
                Image("galleryTree")
                    .resizable()
                    .frame(width: size.width, height: size.height)
                    .allowsHitTesting(false)
            }
            ForEach(Array(range), id: \.self) { place in
                let painting = stage.paintings[place]
                let spot = spots[place - range.lowerBound]
                let middle = fit.point(spot.center)
                GalleryFrameView(painting: painting, slot: spot, scale: fit.uniform, thumbnails: stage.thumbnails,
                                 open: { openPainting(at: place) })
                    .scaleEffect(place == 0 && cheering ? 1.18 : 1)
                    .position(x: middle.x, y: middle.y)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }

    private func emptySign(fit: GalleryWallScale) -> some View {
        SignButton(title: "Mulai", width: 371 * fit.uniform) { router.go(Flow.paint) }
            .position(x: fit.screen.width / 2, y: fit.screen.height * 0.45)
    }

    // MARK: Arrows and hands

    private func arrows(fit: GalleryWallScale) -> some View {
        let half = TornSignButton.size.width / 2 * fit.uniform
        let middleY = fit.point(Self.signMiddle).y
        return ZStack(alignment: .topLeading) {
            TornSignButton(title: hasPrevious ? "Sebelumnya" : "Home", arrow: .left, scale: fit.uniform) { hasPrevious ? go(-1) : router.home() }
                .overlay { ring(for: leftID) }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    previousFrame = $0
                    updateTargets()
                }
                .position(x: Self.signMargin * fit.x + half, y: middleY)
            TornSignButton(title: "Selanjutnya", arrow: .right, scale: fit.uniform) { go(1) }
                .overlay { ring(for: Self.nextID) }
                .opacity(hasNext ? 1 : 0)
                .disabled(!hasNext)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    nextFrame = $0
                    updateTargets()
                }
                .position(x: fit.screen.width - Self.signMargin * fit.x - half, y: middleY)
        }
        .frame(width: fit.screen.width, height: fit.screen.height, alignment: .topLeading)
    }

    private var leftID: String { hasPrevious ? Self.previousID : Self.homeID }

    @ViewBuilder private func ring(for id: String) -> some View {
        if hands.dwell?.id == id, let progress = hands.dwell?.progress, progress > 0 {
            HoldRing(progress: progress, tint: Theme.signInk).scaleEffect(1.8)
        }
    }

    private func handOverlay(fit: GalleryWallScale) -> some View {
        let size = fit.screen
        return ZStack {
            ForEach(hands.cursors) { cursor in
                HandCursor(fist: cursor.fist)
                    .scaleEffect(0.6)
                    .opacity(0.8)
                    .position(x: CGFloat(cursor.position.x) * size.width, y: CGFloat(cursor.position.y) * size.height)
            }
            if let hold = hands.fistHold, let place = place(of: hold.id), let rect = frameRect(place: place, fit: fit) {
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
        hands.onSwipe = { go($0 == .next ? 1 : -1) }
        hands.onPress = { id in
            switch id {
            case Self.homeID: router.home()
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
        guard stage.paintings.indices.contains(place) else { return }
        onButtonPress()
        router.go(Flow.open(stage.paintings[place].id, from: .gallery3D(index: place)))
    }

    // MARK: Hand targets, in view UV

    private func place(of id: String) -> Int? {
        id.hasPrefix(Self.framePrefix) ? Int(id.dropFirst(Self.framePrefix.count)) : nil
    }

    // The box a frame fills on screen, ignoring its small tilt; only frames of the slide in view.
    private func frameRect(place: Int, fit: GalleryWallScale) -> CGRect? {
        let range = slides.paintings(on: current)
        guard range.contains(place) else { return nil }
        let spot = GalleryWall.slots(onSlide: current)[place - range.lowerBound]
        let middle = fit.point(spot.center)
        let width = spot.width * fit.uniform
        let height = width * GalleryWall.frameAspect
        return CGRect(x: middle.x - width / 2, y: middle.y - height / 2, width: width, height: height)
    }

    private func updateTargets() {
        guard viewSize.width > 0, viewSize.height > 0 else { return }
        let fit = GalleryWallScale(screen: viewSize)
        func uv(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX / viewSize.width, y: rect.minY / viewSize.height,
                   width: rect.width / viewSize.width, height: rect.height / viewSize.height)
        }
        var buttons: [HoverTarget] = []
        if !previousFrame.isEmpty { buttons.append(HoverTarget(id: leftID, frame: uv(previousFrame))) }
        if hasNext, !nextFrame.isEmpty { buttons.append(HoverTarget(id: Self.nextID, frame: uv(nextFrame))) }
        hands.buttons = buttons
        hands.frames = !settled ? [] : slides.paintings(on: current).compactMap { place in
            frameRect(place: place, fit: fit).map { HoverTarget(id: Self.framePrefix + String(place), frame: uv($0)) }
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
