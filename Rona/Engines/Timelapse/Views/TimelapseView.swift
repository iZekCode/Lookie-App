//
//  TimelapseView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The replay full screen: paint fills the canvas stroke by stroke, then the saved picture fades in; one round button skips or closes unless the page hides it.
struct TimelapseView: View {
    let stage: TimelapseStage
    var showsButton = true

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                SceneView(scene: stage.scene, pointOfView: stage.cameraNode, options: [.rendersContinuously],
                          antialiasingMode: .multisampling4X)
                if let image = stage.finalImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                        .opacity(stage.showsFinal ? 1 : 0)
                        .animation(.easeInOut(duration: 0.7), value: stage.showsFinal)
                        .allowsHitTesting(false)
                }
                if let camera = stage.camera, !stage.showsFinal {
                    CameraTimelapseView(timelapse: camera, progress: { stage.progress })
                        .frame(width: 240, height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(.white, lineWidth: 4))
                        .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
                        .padding(.top, showsButton ? 24 + Theme.minTap + 12 : 24)
                        .padding(.trailing, 24)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
                if showsButton {
                    Button(action: stage.showsFinal ? stage.finish : stage.skip) {
                        Image(systemName: stage.showsFinal ? "xmark" : "forward.fill")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: Theme.minTap, height: Theme.minTap)
                            .background(Theme.report.gradient, in: Circle())
                            .overlay(Circle().stroke(.white, lineWidth: 4))
                            .shadow(color: Theme.report.opacity(0.4), radius: 10, y: 5)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.tapSound)
                    .accessibilityLabel(stage.showsFinal ? LocalizedStringKey("Tutup") : LocalizedStringKey("Lewati"))
                    .padding(24)
                }
            }
            .animation(.easeInOut(duration: 0.4), value: stage.showsFinal)
            .onAppear { stage.layout(size: proxy.size) }
            .onChange(of: proxy.size) { _, size in stage.layout(size: size) }
        }
        .ignoresSafeArea()
        .background(Color.black)
        .onAppear { stage.start() }
        .onDisappear { stage.stop() }
    }
}
