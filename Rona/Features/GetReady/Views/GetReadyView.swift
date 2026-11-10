//
//  GetReadyView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Calibration before painting: stand inside the dotted guides until they turn green; it moves on by itself, and "Lewati" is there for touch. Sizes follow the Figma frame, 1561 points wide.
struct GetReadyView: View {
    let router: AppRouter
    let templateID: String?
    @State private var stage: GetReadyStage

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    init(router: AppRouter, camera: CameraStage, templateID: String?) {
        self.router = router
        self.templateID = templateID
        _stage = State(initialValue: GetReadyStage(camera: camera) {
            router.go(Flow.ready(templateID: templateID))
        })
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack(alignment: .topLeading) {
                WallBackdrop(size: proxy.size, dim: 0.5)
                content(scale: scale, size: proxy.size)
                TitleSign(title: "Kalibrasi", scale: scale)
                    .frame(width: proxy.size.width, alignment: .top)
                WoodBackButton(scale: scale) { router.go(Flow.paint) }
                    .padding(.leading, 28 * scale)
                    .padding(.top, 24 * scale)
                if stage.mode != .denied && stage.mode != .unavailable {
                    PaperButton(title: "Lewati", scale: scale, action: stage.skip)
                        .padding(.leading, 1247 * scale)
                        .padding(.top, 39 * scale)
                }
            }
        }
        .ignoresSafeArea()
        .onAppear { stage.begin() }
        .onDisappear { stage.end() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { stage.retryCameraIfBlocked() }
        }
    }

    @ViewBuilder private func content(scale: CGFloat, size: CGSize) -> some View {
        let mode = stage.mode
        if mode.showsPicture {
            ZStack(alignment: .topLeading) {
                picture(scale: scale)
                guides(scale: scale)
                note(LocalizedStringKey(stage.hint.text), scale: scale)
            }
        } else if mode == .waking {
            note(LocalizedStringKey(mode.title), scale: scale)
        } else {
            CameraNoticeView(mode: mode, scale: scale, openSettings: openSettings, carryOn: stage.skip)
                .frame(width: size.width, height: size.height)
        }
    }

    // MARK: Picture

    private func picture(scale: CGFloat) -> some View {
        let frame = CGSize(width: 1150, height: 695)
        let aspect = stage.aspect
        let width = max(frame.width, frame.height * aspect)
        let shape = RoundedRectangle(cornerRadius: 50 * scale, style: .continuous)
        return ZStack {
            CameraPreview(previewLayer: stage.previewLayer)
                .frame(width: width * scale, height: width / aspect * scale)
            Color.black.opacity(0.4)
        }
        .frame(width: frame.width * scale, height: frame.height * scale)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white, lineWidth: 10 * scale))
        .offset(x: (780.5 - frame.width / 2) * scale, y: (545.5 - frame.height / 2) * scale)
        .allowsHitTesting(false)
    }

    // The head and shoulders to stand in, drawn as the child would look from about a metre away; white until the child is in the right place, then green.
    private func guides(scale: CGFloat) -> some View {
        let ok = stage.hint.isInBand
        return ZStack(alignment: .topLeading) {
            Image(ok ? "guideBodyGreen" : "guideBodyWhite")
                .resizable()
                .frame(width: 519 * scale, height: 295 * scale)
                .offset(x: 521 * scale, y: 552 * scale)
            Image(ok ? "guideHeadGreen" : "guideHeadWhite")
                .resizable()
                .frame(width: 261.8 * scale, height: 261.8 * scale)
                .offset(x: 649 * scale, y: 303 * scale)
        }
        .animation(.easeOut(duration: 0.15), value: ok)
        .allowsHitTesting(false)
    }

    private func note(_ text: LocalizedStringKey, scale: CGFloat) -> some View {
        ZStack {
            Image("noteSign").resizable().frame(width: 1106 * scale, height: 137 * scale)
            Text(text)
                .font(Theme.signFont(size: Theme.FontSize.title * scale))
                .foregroundStyle(Theme.signInk)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: 1020 * scale)
        }
        .frame(width: 1106 * scale, height: 137 * scale)
        .offset(x: 228 * scale, y: 823 * scale)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

#Preview(traits: .landscapeLeft) {
    GetReadyView(router: AppRouter(route: .instruction(templateID: nil)),
                 camera: CameraStage(source: PoseTracker()), templateID: nil)
}
