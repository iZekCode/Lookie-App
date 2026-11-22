//
//  GallerySlidesView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// The gallery as a row of baked 3D rooms, one per slide: swipe or use the glass arrows at the sides and the camera slides to the next room; touch a frame to open it. Camera hands work too: swipe an open palm to slide, rest it on a button, or hold a fist over a frame. The room follows the clock like the home room.
struct GallerySlidesView: View {
    let router: AppRouter
    let camera: CameraStage
    let clock: RoomClock
    let loader: GalleryRoomLoader
    let start: Int

    @Environment(\.onButtonPress) private var onButtonPress
    @State private var stage: GalleryStage
    @State private var hands = GalleryHandStage()
    @State private var room: GalleryRoom?
    @State private var current = 0
    @State private var cheering: Bool
    @State private var failed = false
    @State private var viewSize = CGSize.zero
    @State private var homeFrame = CGRect.zero
    @State private var previousFrame = CGRect.zero
    @State private var nextFrame = CGRect.zero
    @State private var settled = true
    @State private var settling: Task<Void, Never>?

    private static let space = "rooms"
    private static let previousID = "previous"
    private static let nextID = "next"
    private static let homeID = "home"
    private static let framePrefix = "frame-"

    init(router: AppRouter, repository: any GalleryRepository, camera: CameraStage, clock: RoomClock, loader: GalleryRoomLoader, start: Int,
         justHung: Bool) {
        self.router = router
        self.camera = camera
        self.clock = clock
        self.loader = loader
        self.start = start
        _stage = State(initialValue: GalleryStage(repository: repository))
        _cheering = State(initialValue: justHung)
    }

    private var slides: GallerySlides { GallerySlides(paintingCount: stage.paintings.count) }

    private var hasPrevious: Bool { current > 0 }

    private var hasNext: Bool { current < slides.slideCount - 1 }

    var body: some View {
        GeometryReader { proxy in
            let signWidth = proxy.size.width * 280 / 1561
            ZStack {
                Color.clear
                if let room {
                    RealityRoomView(room: room)
                        .accessibilityHidden(true)
                    pager
                    paintingElements
                    if stage.paintings.isEmpty { emptySign(width: signWidth, in: proxy.size) }
                    buttons(in: proxy.size)
                    handOverlay
                } else if failed {
                    GlassButton(title: "Home", width: signWidth, action: router.home)
                } else {
                    ProgressView().controlSize(.large).tint(.white)
                }
            }
            .coordinateSpace(.named(Self.space))
            .onChange(of: proxy.size, initial: true) { _, size in
                viewSize = size
                if size.height > 0 { room?.layout(aspect: Float(size.width / size.height)) }
                updateTargets()
            }
        }
        .ignoresSafeArea()
        .task { await open() }
        .task(id: "\(room == nil)-\(clock.forced?.rawValue ?? "")") { await followClock() }
        .onChange(of: current) { _, _ in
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

    // MARK: Touch

    private var pager: some View {
        Color.clear
            .contentShape(Rectangle())
            .accessibilityHidden(true)
            .gesture(DragGesture(minimumDistance: 30).onEnded { drag in
                if drag.translation.width < -60 { go(1) } else if drag.translation.width > 60 { go(-1) }
            })
            .gesture(SpatialTapGesture().onEnded { tap in
                guard viewSize.width > 0, viewSize.height > 0 else { return }
                let point = CGPoint(x: tap.location.x / viewSize.width, y: tap.location.y / viewSize.height)
                if let place = slides.paintings(on: current).first(where: { frameRect(place: $0).contains(point) }) {
                    openPainting(at: place)
                }
            })
    }

    private var paintingElements: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(slides.paintings(on: current)), id: \.self) { place in
                let rect = frameRect(place: place)
                Color.clear
                    .frame(width: rect.width * viewSize.width, height: rect.height * viewSize.height)
                    .position(x: rect.midX * viewSize.width, y: rect.midY * viewSize.height)
                    .accessibilityElement()
                    .accessibilityLabel(Text("Lukisan \(place + 1)"))
                    .accessibilityValue(paintedDate(of: place))
                    .accessibilityHint("Ketuk dua kali untuk membuka")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { openPainting(at: place) }
            }
        }
        .allowsHitTesting(false)
    }

    private func paintedDate(of place: Int) -> Text {
        guard stage.paintings.indices.contains(place) else { return Text("") }
        return Text(stage.paintings[place].paintedAt.formatted(.dateTime.day().month(.wide)))
    }

    private func emptySign(width: CGFloat, in size: CGSize) -> some View {
        VStack(spacing: width * 0.14) {
            Text("Belum ada lukisan. Ayo buat!")
                .font(Theme.signFont(size: width * 0.15))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
            GlassButton(title: "Mulai", width: width) { router.go(Flow.paint) }
        }
        .padding(.horizontal, width * 0.3)
        .padding(.vertical, width * 0.22)
        .glassPanel(cornerRadius: width * 0.2)
        .position(x: size.width / 2, y: size.height * 0.45)
    }

    // MARK: Buttons and hands

    // Three round glass buttons: home at the top left, the arrows in the middle of the left and right edges (an arrow shows only when there is a room that way).
    private func buttons(in size: CGSize) -> some View {
        let side = max(Theme.minTap, size.width * 90 / 1561)
        let margin = size.width * 28 / 1561
        return ZStack(alignment: .topLeading) {
            GlassIconButton(symbol: "house.fill", label: "Home", size: side, action: router.home)
                .overlay { ring(for: Self.homeID) }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    homeFrame = $0
                    updateTargets()
                }
                .position(x: margin + side / 2, y: margin + side / 2)
            GlassIconButton(symbol: "chevron.left", label: "Sebelumnya", size: side) { go(-1) }
                .overlay { ring(for: Self.previousID) }
                .opacity(hasPrevious ? 1 : 0)
                .disabled(!hasPrevious)
                .accessibilityHidden(!hasPrevious)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    previousFrame = $0
                    updateTargets()
                }
                .position(x: margin + side / 2, y: size.height / 2)
            GlassIconButton(symbol: "chevron.right", label: "Selanjutnya", size: side) { go(1) }
                .overlay { ring(for: Self.nextID) }
                .opacity(hasNext ? 1 : 0)
                .disabled(!hasNext)
                .accessibilityHidden(!hasNext)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                    nextFrame = $0
                    updateTargets()
                }
                .position(x: size.width - margin - side / 2, y: size.height / 2)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    @ViewBuilder private func ring(for id: String) -> some View {
        if hands.dwell?.id == id, let progress = hands.dwell?.progress, progress > 0 {
            HoldRing(progress: progress, tint: .black).scaleEffect(1.8).accessibilityHidden(true)
        }
    }

    private var handOverlay: some View {
        ZStack {
            ForEach(hands.cursors) { cursor in
                HandCursor(fist: cursor.fist, slot: cursor.slot)
                    .scaleEffect(0.6)
                    .opacity(0.8)
                    .position(x: CGFloat(cursor.position.x) * viewSize.width, y: CGFloat(cursor.position.y) * viewSize.height)
            }
            if let hold = hands.fistHold, let place = place(of: hold.id) {
                let rect = frameRect(place: place)
                HoldRing(progress: hold.progress)
                    .scaleEffect(1.8)
                    .position(x: rect.midX * viewSize.width, y: rect.midY * viewSize.height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Actions

    private func open() async {
        async let loaded: Void = stage.load()
        async let built = loader.ready()
        await loaded
        let room = await built
        guard !Task.isCancelled else { return }
        guard let room else {
            failed = true
            return
        }
        room.attach(thumbnails: stage.thumbnails)
        room.hang(stage.paintings.map(\.id))
        current = slides.slide(containing: max(start, 0))
        room.focus(room: current, animated: false)
        await room.show(clock.time, animated: false)
        guard !Task.isCancelled else { return }
        if viewSize.height > 0 { room.layout(aspect: Float(viewSize.width / viewSize.height)) }
        self.room = room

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
        if cheering {
            try? await Task.sleep(for: .milliseconds(350))
            room.cheer(place: 0)
            cheering = false
        }
    }

    private func followClock() async {
        guard let room else { return }
        while !Task.isCancelled {
            await room.show(clock.time, animated: true)
            try? await Task.sleep(for: .seconds(60))
        }
    }

    private func go(_ steps: Int) {
        let next = slides.stepped(from: current, by: steps)
        guard next != current else { return }
        current = next
        room?.focus(room: next, animated: true)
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

    private func frameRect(place: Int) -> CGRect {
        let aspect = viewSize.height > 0 ? Float(viewSize.width / viewSize.height) : 4.0 / 3.0
        return GalleryRoomLayout.screenFrame(place: place, cameraX: GalleryRoomLayout.cameraX(room: current), aspect: aspect)
    }

    private func updateTargets() {
        guard viewSize.width > 0, viewSize.height > 0 else { return }
        func uv(_ rect: CGRect) -> CGRect {
            CGRect(x: rect.minX / viewSize.width, y: rect.minY / viewSize.height,
                   width: rect.width / viewSize.width, height: rect.height / viewSize.height)
        }
        var targets: [HoverTarget] = []
        if !homeFrame.isEmpty { targets.append(HoverTarget(id: Self.homeID, frame: uv(homeFrame))) }
        if hasPrevious, !previousFrame.isEmpty { targets.append(HoverTarget(id: Self.previousID, frame: uv(previousFrame))) }
        if hasNext, !nextFrame.isEmpty { targets.append(HoverTarget(id: Self.nextID, frame: uv(nextFrame))) }
        hands.buttons = targets
        hands.frames = !settled ? [] : slides.paintings(on: current).map {
            HoverTarget(id: Self.framePrefix + String($0), frame: frameRect(place: $0))
        }
    }
}

#Preview(traits: .landscapeLeft) {
    GallerySlidesView(router: AppRouter(), repository: PreviewWall(), camera: AppServices.shared.camera, clock: RoomClock(), loader: GalleryRoomLoader(clock: RoomClock()), start: 0, justHung: false)
}

// Seven made-up paintings so the preview has two rooms to slide between.
private struct PreviewWall: GalleryRepository {
    func paintings() async throws -> [Painting] {
        (0..<7).map { Painting(templateID: $0 % 2 == 0 ? "cat" : nil, paintedAt: Date().addingTimeInterval(Double(-$0) * 3_600)) }
    }
    func imageData(for id: Painting.ID) async throws -> Data { throw GalleryStoreError.notFound(id) }
    func save(_ painting: Painting, png: Data) async throws {}
    func delete(id: Painting.ID) async throws {}
}
