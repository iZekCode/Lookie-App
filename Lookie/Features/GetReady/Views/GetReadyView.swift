//
//  GetReadyView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Calibration before painting, with almost no words: the iPad's eye opens, an upper-body figure turns from red to green as the iPad sees each part, white dots show the hands it sees, one short note says what to do, two animals fly to be caught, and fists fill a paint bucket. "Lewati" is there for grown-ups. Sizes follow the 1561-point Figma frame.
struct GetReadyView: View {
    let router: AppRouter
    let templateID: String?
    let clock: RoomClock
    let loader: GalleryRoomLoader
    @State private var stage: GetReadyStage
    @State private var eyeOpen = false
    @State private var scene3D = CalibrationScene()
    @State private var driver = FrameDriver()
    @State private var screenSize = CGSize(width: 1561, height: 1100)

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    init(router: AppRouter, camera: CameraStage, sound: SoundBoard? = nil, templateID: String?,
         clock: RoomClock, loader: GalleryRoomLoader) {
        self.router = router
        self.templateID = templateID
        self.clock = clock
        self.loader = loader
        _stage = State(initialValue: GetReadyStage(camera: camera, onCue: { _ in sound?.tap() }) {
            router.go(Flow.ready(templateID: templateID))
        })
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack(alignment: .topLeading) {
                Color.black
                content(scale: scale, size: proxy.size)
                GlassIconButton(symbol: "chevron.backward", label: "Kembali") { router.go(Flow.paint) }
                    .padding(.leading, 28 * scale)
                    .padding(.top, 24 * scale)
                if stage.mode != .denied && stage.mode != .unavailable {
                    GlassButton(title: "Lewati", width: 240 * scale, action: stage.skip)
                        .padding(.trailing, 28 * scale)
                        .padding(.top, 24 * scale)
                        .frame(maxWidth: .infinity, alignment: .topTrailing)
                }
            }
            .onChange(of: proxy.size, initial: true) { _, size in screenSize = size }
        }
        .ignoresSafeArea()
        .onAppear {
            stage.begin()
            withAnimation(.easeInOut(duration: CalibrationFlow.openDuration)) { eyeOpen = true }
            driver.onFrame = { dt in tick(dt: Float(dt)) }
            driver.start()
        }
        .onDisappear {
            driver.stop()
            driver.onFrame = nil
            stage.end()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { stage.retryCameraIfBlocked() }
        }
    }

    @ViewBuilder private func content(scale: CGFloat, size: CGSize) -> some View {
        let mode = stage.mode
        if mode == .denied || mode == .unavailable {
            WallBackground(clock: clock, loader: loader) { wall in
                CameraNoticeView(mode: mode, scale: scale, openSettings: openSettings, carryOn: stage.skip)
                    .frame(width: size.width, height: size.height)
                    .onAppear { wall.show([]) }
            }
            .frame(width: size.width, height: size.height)
        } else {
            cameraScene(scale: scale, size: size)
        }
    }

    // MARK: Camera

    // Where the bucket stands on the camera picture: the same 28-point gap from the screen's right and bottom edges that the body figure keeps on the left.
    private var bucketBase: SIMD2<Float> {
        let size = screenSize
        let fill = ImageFill.rect(imageAspect: stage.aspect, in: size)
        let gap = 28 * size.width / 1561
        let x = size.width - gap - CGFloat(CalibrationScene.bucketHalfWidth) * fill.height
        let y = size.height - gap - CGFloat(CalibrationScene.bucketFootDrop) * fill.height
        return SIMD2(Float((x - fill.minX) / fill.width), Float((y - fill.minY) / fill.height))
    }

    private func tick(dt: Float) {
        let body = stage.bodyFrame
        scene3D.update(dt: dt, aspect: Float(stage.aspect), step: stage.step, critters: stage.critters, fill: stage.fill,
                       head: body?[.nose]?.location, shoulderWidth: body?.shoulders?.width ?? Float(SkeletonOutline.shoulderFraction),
                       bucketBase: bucketBase)
    }

    // The small upper-body figure in the bottom-left corner stays on screen and keeps showing what the iPad sees.
    private func bodyGuide(scale: CGFloat, size: CGSize) -> some View {
        let width = 150 * scale
        return UpperBodyOverlay(seen: stage.seenParts, shoulderWidth: width,
                                shoulderCenter: CGPoint(x: 28 * scale + 1.15 * width, y: size.height - 28 * scale - width))
    }

    // An open hand and a fist take turns above each held animal that is not pouring yet.
    @ViewBuilder private func squeezeHints(in fill: CGRect, scale: CGFloat) -> some View {
        if stage.step == .filling {
            ForEach(Array(stage.critters.enumerated()), id: \.offset) { _, critter in
                if critter.isHeld && !critter.isPouring {
                    let spot = ImageFill.point(critter.position, in: fill)
                    SqueezeHint(size: 110 * scale)
                        .position(x: spot.x, y: spot.y - 200 * scale)
                        .animation(.easeOut(duration: 0.12), value: spot)
                }
            }
        }
    }

    private func cameraScene(scale: CGFloat, size: CGSize) -> some View {
        let fill = ImageFill.rect(imageAspect: stage.aspect, in: size)
        let step = stage.step
        return ZStack(alignment: .topLeading) {
            CameraPreview(previewLayer: stage.previewLayer, fillsView: true)
                .frame(width: size.width, height: size.height)
            Color.black.opacity(0.25)
            CalibrationSceneView(calibration: scene3D)
                .frame(width: fill.width, height: fill.height)
                .position(x: size.width / 2, y: size.height / 2)
            HandDots(frame: stage.handFrame, size: size, opacity: 0.9)
            squeezeHints(in: fill, scale: scale)
            if step.showsBodyGuide { bodyGuide(scale: scale, size: size).transition(.opacity) }
            if let text = CalibrationNote.text(step: step, hint: stage.hint,
                                               allPartsSeen: stage.seenParts.count == UpperBodyPart.allCases.count) {
                note(LocalizedStringKey(text), scale: scale, size: size)
            }
            if case .countdown(let number) = step { countdown(number, scale: scale, size: size) }
        }
        .frame(width: size.width, height: size.height)
        .animation(.easeInOut(duration: 0.4), value: step.showsBodyGuide)
        .mask(eyeMask(size: size))
        .allowsHitTesting(false)
    }

    // The camera picture shows through an eye that opens, so the child sees the iPad wake up and look.
    private func eyeMask(size: CGSize) -> some View {
        Ellipse()
            .frame(width: size.width * (eyeOpen ? 2.2 : 1.1), height: eyeOpen ? size.height * 2.6 : 6)
            .position(x: size.width / 2, y: size.height / 2)
    }

    // The note at the top with one short sentence for the child; the bottom corners belong to the body figure and the bucket.
    private func note(_ text: LocalizedStringKey, scale: CGFloat, size: CGSize) -> some View {
        Text(text)
            .font(Theme.signFont(size: Theme.FontSize.title * scale))
            .foregroundStyle(.black)
            .boldened(.black, by: 1.2 * scale)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 60 * scale)
            .padding(.vertical, 28 * scale)
            .frame(maxWidth: 900 * scale)
            .glassSurface(in: Capsule())
        .position(x: size.width / 2, y: 70 * scale)
        .animation(nil, value: text)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private func countdown(_ number: Int, scale: CGFloat, size: CGSize) -> some View {
        Text(verbatim: "\(number)")
            .font(Theme.signFont(size: 320 * scale))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.6), radius: 12 * scale)
            .id(number)
            .transition(.scale(scale: 1.8).combined(with: .opacity))
            .position(x: size.width / 2, y: size.height / 2)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: number)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

#Preview(traits: .landscapeLeft) {
    GetReadyView(router: AppRouter(route: .instruction(templateID: nil)),
                 camera: CameraStage(source: PoseTracker()), templateID: nil,
                 clock: RoomClock(), loader: AppServices.shared.galleryRoom)
}
