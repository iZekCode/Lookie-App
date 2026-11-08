//
//  GetReadyView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Before painting: stand inside the outline until the ring fills; it moves on by itself, and Skip is there for touch.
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
        ZStack {
            PageBackground()
            content
            VStack {
                HStack {
                    homeButton
                    Spacer()
                }
                Spacer()
            }
            .padding(20)
        }
        .onAppear { stage.begin() }
        .onDisappear { stage.end() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { stage.retryCameraIfBlocked() }
        }
    }

    @ViewBuilder private var content: some View {
        let mode = stage.mode
        if mode.showsPicture {
            VStack(spacing: 16) {
                title(mode.title)
                preview
                hint
                skipButton
            }
            .padding(.vertical, 24)
            .padding(.horizontal, 28)
        } else if mode == .waking {
            VStack(spacing: 24) {
                title(mode.title)
                skipButton
            }
        } else {
            CameraNoticeView(mode: mode, openSettings: openSettings, carryOn: stage.skip)
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 40, weight: .black, design: .rounded))
            .foregroundStyle(Theme.titleGradient)
            .shadow(color: .white, radius: 0, x: 0, y: 2)
    }

    private var homeButton: some View {
        Button(action: router.home) {
            Image(systemName: "house.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: Theme.minTap, height: Theme.minTap)
                .background(Color.green.gradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: Color.green.opacity(0.4), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var skipButton: some View {
        Button(action: stage.skip) {
            Text("Lewati")
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 40)
                .frame(minHeight: Theme.minTap)
                .background(Theme.paint.gradient, in: Capsule())
                .overlay(Capsule().stroke(.white, lineWidth: 4))
                .shadow(color: Theme.paint.opacity(0.4), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    // MARK: Picture

    private var preview: some View {
        GeometryReader { proxy in
            let aspect = stage.aspect
            let width = min(proxy.size.height * aspect, proxy.size.width)
            let edge = stage.hint.isInBand ? Color.green : Color.white
            ZStack {
                CameraPreview(previewLayer: stage.previewLayer)
                SkeletonOutlineShape()
                    .stroke(edge.opacity(0.9),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round,
                                               dash: stage.hint.isInBand ? [] : [14, 10]))
                BodyBonesView(frame: stage.bodyFrame)
            }
            .frame(width: width, height: width / aspect)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(edge, lineWidth: 6))
            .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
    }

    private var hint: some View {
        HStack(spacing: 18) {
            DistanceRingView(hint: stage.hint)
                .scaleEffect(0.7)
                .frame(width: 70, height: 70)
            Text(stage.hint.text)
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 8)
        .background(.white.opacity(0.9), in: Capsule())
        .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
    }
}

#Preview(traits: .landscapeLeft) {
    GetReadyView(router: AppRouter(route: .instruction(templateID: nil)),
                 camera: CameraStage(source: PoseTracker()), templateID: nil)
}
