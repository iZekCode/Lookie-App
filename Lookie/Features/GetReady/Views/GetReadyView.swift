//
//  GetReadyView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Calibration before painting, with almost no words: the iPad's eye opens, an upper-body figure turns from red to green as the iPad sees each part, white dots show the hands it sees, one short note says what to do, a painter's hat drops on, and two brushes wait to be caught and squeezed. "Lewati" is there for grown-ups. Sizes follow the 1561-point Figma frame.
struct GetReadyView: View {
    let router: AppRouter
    let templateID: String?
    let clock: RoomClock
    let loader: GalleryRoomLoader
    @State private var stage: GetReadyStage
    @State private var eyeOpen = false

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    private static let brushColors: [Color] = [Color(red: 0.2, green: 0.55, blue: 0.95), Color(red: 1, green: 0.55, blue: 0.15)]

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
            if step.showsGear {
                hat(in: fill)
                brushes(in: fill, scale: scale)
            }
            if let text = CalibrationNote.text(step: step, hint: stage.hint,
                                               allPartsSeen: stage.seenParts.count == UpperBodyPart.allCases.count) {
                note(LocalizedStringKey(text), scale: scale, size: size)
            }
            if case .countdown(let number) = step { countdown(number, scale: scale, size: size) }
        }
        .frame(width: size.width, height: size.height)
        .animation(.easeInOut(duration: 0.6), value: step.showsGear)
        .mask(eyeMask(size: size))
        .allowsHitTesting(false)
    }

    // The camera picture shows through an eye that opens, so the child sees the iPad wake up and look.
    private func eyeMask(size: CGSize) -> some View {
        Ellipse()
            .frame(width: size.width * (eyeOpen ? 2.2 : 1.1), height: eyeOpen ? size.height * 2.6 : 6)
            .position(x: size.width / 2, y: size.height / 2)
    }

    private func shoulderWidth(in fill: CGRect) -> CGFloat {
        let width = stage.bodyFrame?.shoulders?.width ?? Float(SkeletonOutline.shoulderFraction)
        return CGFloat(width) * fill.width
    }

    @ViewBuilder private func hat(in fill: CGRect) -> some View {
        if let nose = stage.bodyFrame?[.nose]?.location {
            let width = shoulderWidth(in: fill)
            let head = ImageFill.point(nose, in: fill)
            PainterHat(width: width * 0.9)
                .position(x: head.x, y: head.y - width * 0.5)
                .animation(.easeOut(duration: 0.1), value: head)
                .transition(.scale(scale: 2.5).combined(with: .opacity))
        }
    }

    private func brushes(in fill: CGRect, scale: CGFloat) -> some View {
        let catchSize = CGFloat(CalibrationFlow.catchRadius) * fill.height * 2
        return ZStack(alignment: .topLeading) {
            ForEach(Array(stage.brushes.enumerated()), id: \.offset) { index, brush in
                let home = ImageFill.point(brush.home, in: fill)
                let spot = ImageFill.point(brush.position, in: fill)
                if !brush.isHeld {
                    Circle()
                        .strokeBorder(.white.opacity(0.85), style: StrokeStyle(lineWidth: 6 * scale, dash: [18 * scale, 12 * scale]))
                        .frame(width: catchSize, height: catchSize)
                        .position(home)
                    BrushArrows(radius: catchSize / 2)
                        .position(home)
                }
                BrushBuddy(color: Self.brushColors[index % 2], height: 190 * scale,
                           isHeld: brush.isHeld, isSqueezed: brush.isSqueezed)
                    .position(x: spot.x, y: spot.y - (brush.isHeld ? 70 * scale : 0))
                    .animation(.easeOut(duration: 0.12), value: spot)
                if stage.step == .squeezing, brush.isHeld, !brush.isSqueezed {
                    SqueezeHint(size: 110 * scale)
                        .position(x: spot.x, y: spot.y - 240 * scale)
                        .animation(.easeOut(duration: 0.12), value: spot)
                }
            }
        }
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
