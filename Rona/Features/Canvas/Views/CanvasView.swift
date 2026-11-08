//
//  CanvasView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The painting page: the canvas fills the window, with the settings menu at the top left and the eye button at the top right.
struct CanvasView: View {
    let router: AppRouter
    @State private var playground: Playground
    @State private var showingSettings = false
    @State private var confirmingRestart = false
    @State private var confirmingQuit = false

    init(router: AppRouter, templateID: String?) {
        self.router = router
        _playground = State(initialValue: Playground(templateID: templateID))
    }

    var body: some View {
        ZStack {
            CanvasSceneView(playground: playground)
                .ignoresSafeArea()
                .pointerInput(playground.pointer)
            hud
        }
        .onAppear { playground.start() }
        .onDisappear { playground.stop() }
        .confirmationDialog("Ulangi kanvas?", isPresented: $confirmingRestart, titleVisibility: .visible) {
            Button("Ulangi", role: .destructive, action: playground.restartCanvas)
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

    private var hud: some View {
        VStack {
            HStack(alignment: .top) {
                RoundButton(symbol: "gearshape.fill", tint: .indigo) { showingSettings.toggle() }
                    .popover(isPresented: $showingSettings, arrowEdge: .top) { settingsPanel }
                Spacer()
                RoundButton(symbol: playground.settings.showCamera ? "eye.fill" : "eye.slash.fill",
                            tint: playground.settings.showCamera ? .teal : .gray) {
                    withAnimation(.easeInOut(duration: 0.2)) { playground.settings.showCamera.toggle() }
                }
            }
            Spacer()
        }
        .padding(20)
    }

    private var settingsPanel: some View {
        @Bindable var playground = playground
        return CanvasSettingsPanel(
            settings: $playground.settings,
            hasDrawing: playground.hasDrawing,
            hasGuide: playground.templateID != nil,
            saveImage: {},
            restart: {
                showingSettings = false
                confirmingRestart = true
            },
            quit: {
                showingSettings = false
                if playground.hasDrawing { confirmingQuit = true } else { router.home() }
            })
    }
}

#Preview(traits: .landscapeLeft) {
    CanvasView(router: AppRouter(route: .canvas(templateID: nil)), templateID: nil)
}
