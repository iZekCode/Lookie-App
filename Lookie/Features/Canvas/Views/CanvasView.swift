//
//  CanvasView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The painting page: the canvas fills the window; a tap on it shows wooden slices at the top left (leave, settings, camera picture, undo and, on a template, the spoken guide) and the "Selesai" sign at the top right, which hide again on the next tap or after 5 seconds. While the review page is up (`covered`) the page stays in place, hidden and paused, so going back to paint shows the same 3D view: a scene moved into a new 3D view draws nothing.
struct CanvasView: View {
    let router: AppRouter
    let camera: CameraStage
    let playground: Playground
    var covered = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var showingSettings = false
    @State private var confirmingRestart = false
    @State private var confirmingQuit = false
    @State private var keepsCamera = false
    @State private var reveal = ButtonReveal()
    @State private var onBreak = false
    @State private var celebrating = false

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                if cameraOverFabric {
                    backdropLayers(size: proxy.size)
                        .blur(radius: showingSettings ? 5 : 0)
                } else {
                    Color(uiColor: RealityEasel.roomColor)
                }
                CanvasSceneView(playground: playground)
                    .ignoresSafeArea()
                    .accessibilityElement()
                    .accessibilityLabel("Kanvas lukis")
                    .accessibilityHint("Gerakkan tangan di depan kamera untuk melukis, atau geser jari di layar.")
                    .accessibilityAddTraits(.allowsDirectInteraction)
                    .pointerInput(playground.pointer)
                    .simultaneousGesture(TapGesture().onEnded { reveal.tap(at: Date()) })
                    .blur(radius: showingSettings ? 5 : 0)
                if cameraOverFabric {
                    HandDotsLayer(playground: playground, size: proxy.size)
                        .blur(radius: showingSettings ? 5 : 0)
                }
                hud(scale: scale)
                    .blur(radius: showingSettings ? 5 : 0)
                if onBreak {
                    BreakView(hasArtwork: playground.hasDrawing, seeArtwork: saveImage, carryOn: endBreak)
                        .transition(.opacity)
                }
                if celebrating {
                    CelebrationView(keepPainting: keepPainting, finish: finishCelebrating)
                        .transition(.opacity)
                }
                if let parade = playground.parade {
                    CelebrationParadeView(parade: parade)
                }
                if showingSettings {
                    settingsBoard(scale: scale)
                        .transition(.opacity)
                }
            }
        }
        .ignoresSafeArea()
        .opacity(covered ? 0 : 1)
        .allowsHitTesting(!covered)
        .accessibilityHidden(covered)
        .animation(.easeInOut(duration: 0.2), value: showingSettings)
        .hidesButtonsInTime($reveal)
        .onChange(of: cameraOverFabric, initial: true) { _, over in playground.setBoardVisible(!over) }
        .onAppear { if !covered { resume() } }
        .onDisappear {
            pause()
            if !keepsCamera { camera.stop() }
        }
        .onChange(of: covered) { _, covered in covered ? pause() : resume() }
        .animation(.easeInOut(duration: 0.6), value: onBreak)
        .animation(.easeInOut(duration: 0.4), value: celebrating)
        .onChange(of: showingSettings) { _, showing in
            playground.isAway = showing || onBreak || celebrating
            if !showing { playground.saveSettings() }
        }
        .onChange(of: playground.celebrationIsDue) { _, due in
            guard due else { return }
            startCelebration()
        }
        .onChange(of: playground.breakIsDue) { _, due in
            guard due else { return }
            startBreak()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .inactive { playground.saveSettings() }
            if phase == .inactive, !covered { playground.saveDraft() }
            guard phase == .active, camera.status.isBlocked else { return }
            camera.start()
        }
        .glassDialog("Ulangi kanvas?", isPresented: $confirmingRestart, onConfirm: playground.restartCanvas)
        .glassDialog("Keluar tanpa menyimpan?", isPresented: $confirmingQuit, onConfirm: leave)
    }

    // The slices at the top left and the "Selesai" sign at the top right; they only show, and only take touches, while revealed.
    private func hud(scale: CGFloat) -> some View {
        let shown = reveal.hidesAt != nil
        return ZStack(alignment: .topLeading) {
            HStack(spacing: 16 * scale) {
                GlassIconButton(symbol: "chevron.left", label: "Keluar", size: 86 * scale) {
                    reveal.hide()
                    quit()
                }
                GlassIconButton(symbol: "gearshape.fill", label: "Pengaturan", size: 86 * scale) {
                    reveal.hide()
                    showingSettings = true
                }
                cameraButton(scale: scale)
                GlassIconButton(symbol: "arrow.uturn.backward", label: "Urungkan", size: 86 * scale) {
                    playground.undoStroke()
                    reveal.keepUp(at: Date())
                }
                .opacity(playground.canUndo ? 1 : 0.4)
                .disabled(!playground.canUndo)
            }
            .padding(.leading, 28 * scale)
            .padding(.top, 28 * scale)
            GlassButton(title: "Selesai", width: 250 * scale, action: saveImage)
                .frame(maxWidth: .infinity, alignment: .topTrailing)
                .padding(.trailing, 28 * scale)
                .padding(.top, 28 * scale)
        }
        .revealed(shown)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .bottom) { cameraNote }
    }

    private func cameraButton(scale: CGFloat) -> some View {
        let on = playground.cameraMode == .overlay
        return GlassIconButton(symbol: on ? "video.fill" : "video.slash.fill", label: "Kamera", size: 86 * scale) {
            playground.cameraMode = playground.cameraMode.toggled
            reveal.keepUp(at: Date())
        }
        .accessibilityValue(on ? Text("Nyala") : Text("Mati"))
    }

    private func quit() {
        if playground.hasDrawing { confirmingQuit = true } else { leave() }
    }

    private func leave() {
        playground.dropDraft()
        router.home()
    }

    private var cameraOverFabric: Bool {
        playground.cameraMode.showsOverlay(cameraRunning: camera.status.isRunning)
    }

    // The fabric with the see-through camera picture over it, both filling the window; the 3D view with the paint sits on top of them.
    private func backdropLayers(size: CGSize) -> some View {
        ZStack {
            Image(decorative: "canvasFabric")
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
        return SettingsBoard(settings: $playground.settings, scale: scale, hasVoice: playground.templateID != nil,
                             dismiss: { showingSettings = false }) {
            GlassButton(title: "Mulai Ulang", width: 280 * scale) {
                showingSettings = false
                confirmingRestart = true
            }
            GlassButton(title: "Lanjutkan", width: 280 * scale) { showingSettings = false }
        }
    }

    @ViewBuilder private var cameraNote: some View {
        if let note = CameraNote(status: camera.status) {
            Label(LocalizedStringKey(note.text), systemImage: note.symbol)
                .scaledFont(size: 22, weight: .heavy, design: .rounded)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 36, style: .continuous))
                .frame(maxWidth: 760)
                .padding(.horizontal, 24)
                .allowsHitTesting(false)
                .padding(.bottom, 20)
        }
    }

    // Saves the painting by itself first, then fades in the break panel so nothing is lost.
    private func startBreak() {
        reveal.hide()
        showingSettings = false
        onBreak = true
        playground.isAway = true
        guard playground.hasDrawing, let draft = playground.finishPainting() else { return }
        let store = AppServices.shared.localStore
        let sync = AppServices.shared.sync
        let reminder = AppServices.shared.reminder
        let saver = ReviewSaver(gallery: store, stats: store, layers: store, afterSave: {
            await reminder.refresh()
            await sync.run()
        })
        Task { try? await saver.save(draft) }
    }

    private func endBreak() {
        playground.endBreak()
        onBreak = false
        playground.isAway = showingSettings || celebrating
    }

    private func startCelebration() {
        playground.celebrationSeen()
        guard !onBreak, !showingSettings else { return }
        reveal.hide()
        playground.isAway = true
        playground.isCelebrating = true
        celebrating = true
    }

    private func keepPainting() {
        celebrating = false
        playground.isCelebrating = false
        playground.isAway = showingSettings || onBreak
    }

    private func finishCelebrating() {
        celebrating = false
        playground.isCelebrating = false
        saveImage()
    }

    // Starts the frame loop and listens to the camera; the page is on screen.
    private func resume() {
        keepsCamera = false
        playground.isAway = showingSettings || onBreak || celebrating
        playground.start()
        camera.hands.listen(owner: playground) { [playground] frame in playground.ingest(frame) }
        camera.listenToBody(owner: playground) { [playground] frame in playground.ingest(frame) }
        camera.start()
    }

    // Stops the frame loop and stops listening; the painting stays as it is.
    private func pause() {
        playground.isAway = true
        playground.stop()
        camera.hands.stopListening(owner: playground)
        camera.stopListeningToBody(owner: playground)
    }

    private func saveImage() {
        guard let draft = playground.finishPainting() else { return }
        ReviewDraftShelf.shared.put(draft)
        playground.saveDraft()
        playground.startNextDraft()
        playground.endBreak()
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
               playground: Playground(templateID: nil))
}
