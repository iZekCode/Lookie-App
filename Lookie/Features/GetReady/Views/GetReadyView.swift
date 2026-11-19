//
//  GetReadyView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Calibration before painting, with almost no words: the iPad's eye opens, an upper-body figure turns from red to green as the iPad sees each part, white dots show the hands it sees, one short note says what to do, two animals fly to be caught, and each fist fills its own paint bucket. "Lewati" is there for grown-ups. Sizes follow the 1561-point Figma frame.
struct GetReadyView: View {
    let router: AppRouter
    let templateID: String?
    let clock: RoomClock
    let loader: GalleryRoomLoader
    @State private var stage: GetReadyStage
    @State private var eyeOpen = false
    @State private var scene3D = CalibrationScene()
    @State private var hat3D = CalibrationHatScene()
    @State private var driver = FrameDriver()
    @State private var voice: GuideVoice
    @State private var screenSize = CGSize(width: 1561, height: 1100)

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    init(router: AppRouter, camera: CameraStage, sound: SoundBoard? = nil, templateID: String?,
         clock: RoomClock, loader: GalleryRoomLoader) {
        self.router = router
        self.templateID = templateID
        self.clock = clock
        self.loader = loader
        let voice = GuideVoice()
        _voice = State(initialValue: voice)
        _stage = State(initialValue: GetReadyStage(camera: camera, onCue: { _ in sound?.tap() },
                                                   speak: { voice.play(fileNames: [$0]) }, isSpeaking: { voice.isSpeaking }) {
            router.go(Flow.ready(templateID: templateID))
        })
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack(alignment: .topLeading) {
                Color.black
                content(scale: scale, size: proxy.size)
                topBar(scale: scale)
                #if DEBUG
                handFilterPicker(scale: scale)
                #endif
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
            voice.stop()
            stage.end()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { stage.retryCameraIfBlocked() }
        }
        .onChange(of: stage.line?.text) { _, text in
            guard let text else { return }
            AccessibilityNotification.Announcement(String(localized: String.LocalizationValue(text))).post()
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

    private var bucketBases: [SIMD2<Float>] {
        let size = screenSize
        let fill = ImageFill.rect(imageAspect: stage.aspect, in: size)
        let gap = 28 * size.width / 1561
        let y = size.height - gap - CGFloat(CalibrationBucket.footDrop) * fill.height
        let v = Float((y - fill.minY) / fill.height)
        return CalibrationLayout.bucketCenters(halfWidth: CalibrationBucket.halfWidth, viewWidth: Float(size.width / fill.height),
                                               aspect: Float(stage.aspect))
            .map { SIMD2($0, v) }
    }

    private func tick(dt: Float) {
        let body = stage.bodyFrame
        hat3D.update(dt: dt, aspect: Float(stage.aspect), step: stage.step, head: body?[.nose]?.location,
                     shoulderWidth: body?.shoulders?.width ?? Float(SkeletonOutline.shoulderFraction))
        scene3D.update(dt: dt, aspect: Float(stage.aspect), step: stage.step, critters: stage.critters, fills: stage.fills,
                       bucketBases: bucketBases)
    }

    private func bodyGuide(scale: CGFloat, size: CGSize) -> some View {
        let width = 140 * scale
        return UpperBodyOverlay(seen: stage.seenParts, shoulderWidth: width,
                                shoulderCenter: CGPoint(x: size.width / 2, y: size.height - 28 * scale - 1.54 * width))
    }

    private func cameraScene(scale: CGFloat, size: CGSize) -> some View {
        let fill = ImageFill.rect(imageAspect: stage.aspect, in: size)
        let step = stage.step
        return ZStack(alignment: .topLeading) {
            CameraPreview(previewLayer: stage.previewLayer, fillsView: true)
                .frame(width: size.width, height: size.height)
                .accessibilityHidden(true)
            Color.black.opacity(0.25)
            CalibrationSceneView(scene: hat3D.scene, cameraNode: hat3D.cameraNode)
                .frame(width: fill.width, height: fill.height)
                .position(x: size.width / 2, y: size.height / 2)
            HandDots(frame: stage.handFrame, size: size, opacity: 0.9)
                .accessibilityHidden(true)
            #if DEBUG
            HandFilterDebugView(frame: stage.handFrame, size: size)
            #endif
            if step.showsBodyGuide { bodyGuide(scale: scale, size: size).transition(.opacity) }
            CalibrationSceneView(scene: scene3D.scene, cameraNode: scene3D.cameraNode)
                .frame(width: fill.width, height: fill.height)
                .position(x: size.width / 2, y: size.height / 2)
            if case .countdown(let number) = step { countdown(number, scale: scale, size: size) }
        }
        .frame(width: size.width, height: size.height)
        .animation(.easeInOut(duration: 0.4), value: step.showsBodyGuide)
        .mask(eyeMask(size: size))
        .allowsHitTesting(false)
    }

    #if DEBUG
    // For grown-ups testing: switches how the child's hands are told apart from people behind, to compare the three ways.
    private func handFilterPicker(scale: CGFloat) -> some View {
        Picker("Hand filter", selection: $stage.handFilter) {
            ForEach(HandFilterMode.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        .frame(width: 480)
        .padding(8)
        .background(.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        .padding(.leading, 28 * scale)
        .padding(.top, 200 * scale)
    }
    #endif

    private func eyeMask(size: CGSize) -> some View {
        Ellipse()
            .frame(width: size.width * (eyeOpen ? 2.2 : 1.1), height: eyeOpen ? size.height * 2.6 : 6)
            .position(x: size.width / 2, y: size.height / 2)
    }

    // The top bar: back arrow, the note with one short sentence for the child (it takes what room is left between the buttons), and "Lewati"; the bottom middle belongs to the body figure and then to the two buckets.
    private func topBar(scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 16 * scale) {
            GlassIconButton(symbol: "chevron.backward", label: "Kembali") { router.go(Flow.paint) }
            if let text = stage.line?.text, stage.mode != .denied && stage.mode != .unavailable {
                note(LocalizedStringKey(text), scale: scale)
                    .frame(maxWidth: .infinity)
            } else {
                Spacer(minLength: 0)
            }
            if stage.mode != .denied && stage.mode != .unavailable {
                GlassButton(title: "Lewati", width: 240 * scale, action: stage.skip)
            }
        }
        .padding(.horizontal, 28 * scale)
        .padding(.top, 24 * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func note(_ text: LocalizedStringKey, scale: CGFloat) -> some View {
        Text(text)
            .font(Theme.signFont(size: Theme.FontSize.title * scale))
            .foregroundStyle(.black)
            .boldened(.black, by: 1.2 * scale)
            .wrapsAtLargeText()
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 40 * scale)
            .padding(.vertical, 28 * scale)
            .frame(maxWidth: 900 * scale)
            .glassSurface(in: RoundedRectangle(cornerRadius: 70 * scale, style: .continuous))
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
