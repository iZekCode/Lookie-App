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
        }
        .ignoresSafeArea()
        .onAppear {
            stage.begin()
            withAnimation(.easeInOut(duration: CalibrationFlow.openDuration)) { eyeOpen = true }
        }
        .onDisappear { stage.end() }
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

    private func cameraScene(scale: CGFloat, size: CGSize) -> some View {
        let fill = ImageFill.rect(imageAspect: stage.aspect, in: size)
        let step = stage.step
        return ZStack(alignment: .topLeading) {
            CameraPreview(previewLayer: stage.previewLayer, fillsView: true)
                .frame(width: size.width, height: size.height)
            Color.black.opacity(0.25)
            if step == .opening || step == .finding {
                UpperBodyOverlay(seen: stage.seenParts,
                                 shoulderWidth: SkeletonOutline.shoulderFraction * fill.width,
                                 shoulderCenter: CGPoint(x: size.width / 2, y: size.height * 0.58))
                    .transition(.opacity)
            }
            HandDots(frame: stage.handFrame, size: size, opacity: 0.9)
            if let text = CalibrationNote.text(step: step, hint: stage.hint,
                                               allPartsSeen: stage.seenParts.count == UpperBodyPart.allCases.count) {
                note(LocalizedStringKey(text), scale: scale, size: size)
            }
            if case .countdown(let number) = step { countdown(number, scale: scale, size: size) }
        }
        .frame(width: size.width, height: size.height)
        .mask(eyeMask(size: size))
        .allowsHitTesting(false)
    }

    // The camera picture shows through an eye that opens, so the child sees the iPad wake up and look.
    private func eyeMask(size: CGSize) -> some View {
        Ellipse()
            .frame(width: size.width * (eyeOpen ? 2.2 : 1.1), height: eyeOpen ? size.height * 2.6 : 6)
            .position(x: size.width / 2, y: size.height / 2)
    }

    // The paper note at the bottom with one short sentence for the child.
    private func note(_ text: LocalizedStringKey, scale: CGFloat, size: CGSize) -> some View {
        Text(text)
            .font(Theme.signFont(size: Theme.FontSize.title * scale))
            .foregroundStyle(.black)
            .boldened(.black, by: 1.2 * scale)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 60 * scale)
            .padding(.vertical, 28 * scale)
            .frame(maxWidth: 1106 * scale)
            .glassSurface(in: Capsule())
        .position(x: size.width / 2, y: size.height - 95 * scale)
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
