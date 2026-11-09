//
//  CanvasView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The painting page: the canvas fills the window, with the gear at the top left and the "Simpan" sign at the top right.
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
        _playground = State(initialValue: Playground(templateID: templateID, sound: sound))
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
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
        .onAppear {
            playground.start()
            camera.hands.listen(owner: playground) { [playground] frame in playground.ingest(frame) }
            camera.listenToBody(owner: playground) { [playground] frame in playground.ingest(frame) }
            camera.start()
            camera.timelapse.reset()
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
        .confirmationDialog("Ulangi kanvas?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("Ulangi", role: .destructive) {
                camera.timelapse.reset()
                playground.restartCanvas()
            }
            Button("Batal", role: .cancel) {}
        } message: {
            Text("Semua cat di kanvas akan dihapus.")
        }
        .confirmationDialog("Keluar tanpa menyimpan?", isPresented: $confirmingQuit, titleVisibility: .visible) {
            Button("Keluar", role: .destructive, action: router.home)
            Button("Lanjut menggambar", role: .cancel) {}
        } message: {
            Text("Lukisan ini belum disimpan.")
        }
    }

    // The gear at the top left, the "Simpan" sign at the top right and, under it, the camera picture when it is switched on in the settings.
    private func hud(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            WoodSliceButton(scale: scale) { showingSettings = true }
                .padding(.leading, 28 * scale)
                .padding(.top, 28 * scale)
            VStack(alignment: .trailing, spacing: 12) {
                PaperButton(title: "Simpan", scale: scale, action: saveImage)
                if playground.settings.showCamera && camera.status.isRunning {
                    cameraCard.transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .topTrailing)))
                }
            }
            .frame(maxWidth: .infinity, alignment: .topTrailing)
            .padding(.trailing, 64 * scale)
            .padding(.top, 39 * scale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .top) { cameraNote }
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

    private var cameraCard: some View {
        let height: CGFloat = 180
        let width = height * max(playground.imageAspect, 0.3)
        return ZStack {
            CameraPreview(previewLayer: camera.previewLayer)
            Canvas { context, size in
                for hand in playground.previewHands {
                    for joint in hand {
                        let p = CGPoint(x: joint.x * size.width, y: joint.y * size.height)
                        context.fill(Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6)), with: .color(.white))
                    }
                }
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(.white, lineWidth: 4))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
        .allowsHitTesting(false)
    }

    // Photographs the painting and takes it to the review page; the camera stays on for the hands there.
    private func saveImage() {
        guard var draft = playground.finishPainting() else { return }
        draft.cameraTimelapse = camera.timelapse.snapshot()
        ReviewDraftShelf.shared.put(draft)
        keepsCamera = true
        router.go(Flow.saved(draftID: draft.id))
    }
}

#Preview(traits: .landscapeLeft) {
    CanvasView(router: AppRouter(route: .canvas(templateID: nil)), camera: CameraStage(source: PoseTracker()),
               templateID: nil)
}
