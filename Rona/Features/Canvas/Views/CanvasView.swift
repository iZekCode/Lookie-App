//
//  CanvasView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The painting page: the canvas fills the window; a tap on it shows wooden slices at the top left (leave, settings, start over, camera picture and, on a template, the spoken guide) and the "Selesai" sign at the top right, which hide again on the next tap or after 5 seconds.
struct CanvasView: View {
    let router: AppRouter
    let camera: CameraStage
    @State private var playground: Playground
    @Environment(\.scenePhase) private var scenePhase
    @State private var showingSettings = false
    @State private var confirmingRestart = false
    @State private var confirmingQuit = false
    @State private var keepsCamera = false
    @State private var reveal = ButtonReveal()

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
                    .simultaneousGesture(TapGesture().onEnded { reveal.tap(at: Date()) })
                    .blur(radius: showingSettings ? 5 : 0)
                if cameraOverFabric {
                    HandDotsLayer(playground: playground, size: proxy.size)
                        .blur(radius: showingSettings ? 5 : 0)
                }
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
        .hidesButtonsInTime($reveal)
        .onChange(of: cameraOverFabric, initial: true) { _, over in playground.setBoardVisible(!over) }
        .onAppear {
            playground.start()
            camera.hands.listen(owner: playground) { [playground] frame in playground.ingest(frame) }
            camera.listenToBody(owner: playground) { [playground] frame in playground.ingest(frame) }
            camera.start()
        }
        .onDisappear {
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
        .signDialog("Ulangi kanvas?", isPresented: $confirmingRestart, onConfirm: playground.restartCanvas)
        .signDialog("Keluar tanpa menyimpan?", isPresented: $confirmingQuit, onConfirm: router.home)
    }

    // The slices at the top left and the "Selesai" sign at the top right; they only show, and only take touches, while revealed.
    private func hud(scale: CGFloat) -> some View {
        let shown = reveal.hidesAt != nil
        return ZStack(alignment: .topLeading) {
            HStack(spacing: 16 * scale) {
                WoodSliceButton(scale: scale, symbol: "chevron.left", label: "Keluar") {
                    reveal.hide()
                    quit()
                }
                WoodSliceButton(scale: scale) {
                    reveal.hide()
                    showingSettings = true
                }
                WoodSliceButton(scale: scale, symbol: "arrow.counterclockwise", label: "Ulangi") {
                    reveal.hide()
                    confirmingRestart = true
                }
                cameraButton(scale: scale)
                if playground.templateID != nil { guideButton(scale: scale) }
            }
            .padding(.leading, 28 * scale)
            .padding(.top, 28 * scale)
            PaperButton(title: "Selesai", scale: scale, action: saveImage)
                .frame(maxWidth: .infinity, alignment: .topTrailing)
                .padding(.trailing, 28 * scale)
                .padding(.top, 28 * scale)
        }
        .revealed(shown)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .top) { cameraNote }
    }

    // Flips between the plain fabric and the see-through camera picture over it; the sign shows which one is on.
    private func cameraButton(scale: CGFloat) -> some View {
        let on = playground.settings.cameraMode == .overlay
        return WoodSliceButton(scale: scale, symbol: on ? "video.fill" : "video.slash.fill", label: "Kamera") {
            playground.settings.cameraMode = playground.settings.cameraMode.toggled
            reveal.keepUp(at: Date())
        }
        .accessibilityValue(on ? Text("Nyala") : Text("Mati"))
    }

    // Turns the spoken guide on or off (only on a template); the dotted picture stays either way.
    private func guideButton(scale: CGFloat) -> some View {
        let on = playground.settings.voiceGuide
        return WoodSliceButton(scale: scale, symbol: on ? "speaker.wave.2.fill" : "speaker.slash.fill", label: "Panduan") {
            playground.settings.voiceGuide.toggle()
            reveal.keepUp(at: Date())
        }
        .accessibilityValue(on ? Text("Nyala") : Text("Mati"))
    }

    private func quit() {
        if playground.hasDrawing { confirmingQuit = true } else { router.home() }
    }

    private var cameraOverFabric: Bool {
        playground.settings.cameraMode.showsOverlay(cameraRunning: camera.status.isRunning)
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
            resume: { showingSettings = false })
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

    // Photographs the painting and takes it to the review page; the camera stays on for the hands there.
    private func saveImage() {
        guard let draft = playground.finishPainting() else { return }
        ReviewDraftShelf.shared.put(draft)
        PlaygroundShelf.shared.put(playground)
        keepsCamera = true
        router.go(Flow.saved(draftID: draft.id))
    }
}

// The hand dots over the see-through camera picture, a bit bolder than the picture itself (0.3 see-through) so the hands stay easy to follow; its own view so the page does not redraw on every camera frame.
private struct HandDotsLayer: View {
    let playground: Playground
    let size: CGSize

    var body: some View {
        HandDots(frame: playground.handFrame, size: size, opacity: 0.6)
    }
}

#Preview(traits: .landscapeLeft) {
    CanvasView(router: AppRouter(route: .canvas(templateID: nil)), camera: CameraStage(source: PoseTracker()),
               templateID: nil)
}
