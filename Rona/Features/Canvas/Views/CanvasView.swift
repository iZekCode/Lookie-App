//
//  CanvasView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The painting page: the canvas fills the window, with the gear at the top left and the "Selesai" sign at the top right.
struct CanvasView: View {
    let router: AppRouter
    let camera: CameraStage
    @State private var playground: Playground
    @Environment(\.scenePhase) private var scenePhase
    @State private var showingSettings = false
    @State private var confirmingRestart = false
    @State private var confirmingQuit = false
    @State private var keepsCamera = false

    init(router: AppRouter, camera: CameraStage, sound: SoundBoard? = nil, templateID: String?) {
        self.router = router
        self.camera = camera
        _playground = State(initialValue: PlaygroundShelf.shared.take(templateID: templateID)
            ?? Playground(templateID: templateID, sound: sound))
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                if cameraOverFabric {
                    backdropLayers(size: proxy.size)
                        .blur(radius: showingSettings ? 5 : 0)
                }
                CanvasSceneView(playground: playground)
                    .ignoresSafeArea()
                    .pointerInput(playground.pointer)
                    .blur(radius: showingSettings ? 5 : 0)
                hud(scale: scale)
                    .blur(radius: showingSettings ? 5 : 0)
                if showingSettings {
                    settingsBoard(scale: scale)
                        .transition(.opacity)
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.2), value: showingSettings)
        .onChange(of: cameraOverFabric, initial: true) { _, over in playground.setBoardVisible(!over) }
        .onAppear {
            playground.start()
            camera.hands.listen(owner: playground) { [playground] frame in playground.ingest(frame) }
            camera.listenToBody(owner: playground) { [playground] frame in playground.ingest(frame) }
            camera.start()
            if !playground.comesBack { camera.timelapse.reset() }
            camera.timelapse.isRecording = true
        }
        .onDisappear {
            camera.timelapse.isRecording = false
            playground.stop()
            camera.hands.stopListening(owner: playground)
            camera.stopListeningToBody(owner: playground)
            if !keepsCamera { camera.stop() }
        }
        .onChange(of: showingSettings) { _, showing in playground.isAway = showing }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, camera.status.isBlocked else { return }
            camera.start()
        }
        .signDialog("Ulangi kanvas?", isPresented: $confirmingRestart) {
            camera.timelapse.reset()
            playground.restartCanvas()
        }
        .signDialog("Keluar tanpa menyimpan?", isPresented: $confirmingQuit, onConfirm: router.home)
    }

    // The gear at the top left, the "Selesai" sign at the top right and, in the middle of the top edge, the small camera picture when the settings choose option 2.
    private func hud(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            WoodSliceButton(scale: scale) { showingSettings = true }
                .padding(.leading, 28 * scale)
                .padding(.top, 28 * scale)
            PaperButton(title: "Selesai", scale: scale, action: saveImage)
                .frame(maxWidth: .infinity, alignment: .topTrailing)
                .padding(.trailing, 28 * scale)
                .padding(.top, 28 * scale)
            if playground.settings.cameraMode.showsCorner(cameraRunning: camera.status.isRunning) {
                cameraCard
                    .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .top)))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .padding(.top, 28 * scale)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .top) { cameraNote }
    }

    private var cameraOverFabric: Bool {
        playground.settings.cameraMode.showsFull(cameraRunning: camera.status.isRunning)
    }

    // The fabric with the see-through camera picture over it, both filling the window; the 3D view with the paint sits on top of them.
    private func backdropLayers(size: CGSize) -> some View {
        ZStack {
            Image("canvasFabric")
                .resizable()
                .scaledToFill()
            CameraPreview(previewLayer: camera.previewLayer, fillsView: true)
                .opacity(CameraMode.cameraOpacity)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .allowsHitTesting(false)
    }

    private func settingsBoard(scale: CGFloat) -> some View {
        @Bindable var playground = playground
        return CanvasSettingsBoard(
            settings: $playground.settings,
            scale: scale,
            hasGuide: playground.templateID != nil,
            resume: { showingSettings = false },
            restart: {
                showingSettings = false
                confirmingRestart = true
            },
            quit: {
                showingSettings = false
                if playground.hasDrawing { confirmingQuit = true } else { router.home() }
            })
    }

    @ViewBuilder private var cameraNote: some View {
        if let note = CameraNote(status: camera.status) {
            Label(LocalizedStringKey(note.text), systemImage: note.symbol)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.white.opacity(0.9), in: Capsule())
                .allowsHitTesting(false)
                .padding(.top, 20)
        }
    }

    // The small camera picture in the wooden frame of the gallery; the picture fills the frame's card, so the hand dots are placed with the same cut.
    private var cameraCard: some View {
        let aspect = max(playground.imageAspect, 0.3)
        return FigureFrame(width: 260) {
            ZStack {
                CameraPreview(previewLayer: camera.previewLayer, fillsView: true)
                Canvas { context, size in
                    let fillsWidth = size.width / size.height < aspect
                    let shown = fillsWidth ? CGSize(width: size.height * aspect, height: size.height)
                                           : CGSize(width: size.width, height: size.width / aspect)
                    let origin = CGPoint(x: (size.width - shown.width) / 2, y: (size.height - shown.height) / 2)
                    for hand in playground.previewHands {
                        for joint in hand {
                            let p = CGPoint(x: origin.x + joint.x * shown.width, y: origin.y + joint.y * shown.height)
                            context.fill(Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6)), with: .color(.white))
                        }
                    }
                }
            }
        }
        .shadow(color: .black.opacity(0.25), radius: 5.333, x: 6.667, y: 6.667)
        .allowsHitTesting(false)
    }

    // Photographs the painting and takes it to the review page; the camera stays on for the hands there.
    private func saveImage() {
        guard var draft = playground.finishPainting() else { return }
        draft.cameraTimelapse = camera.timelapse.snapshot()
        ReviewDraftShelf.shared.put(draft)
        PlaygroundShelf.shared.put(playground)
        keepsCamera = true
        router.go(Flow.saved(draftID: draft.id))
    }
}

#Preview(traits: .landscapeLeft) {
    CanvasView(router: AppRouter(route: .canvas(templateID: nil)), camera: CameraStage(source: PoseTracker()),
               templateID: nil)
}
