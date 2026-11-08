//
//  TimelapseView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The replay full screen: paint fills the canvas stroke by stroke, then the saved picture fades in; one round button skips or closes.
struct TimelapseView: View {
    let stage: TimelapseStage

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
                .buttonStyle(.plain)
                .accessibilityLabel(stage.showsFinal ? "Tutup" : "Lewati")
                .padding(24)
            }
            .onAppear { stage.layout(size: proxy.size) }
            .onChange(of: proxy.size) { _, size in stage.layout(size: size) }
        }
        .ignoresSafeArea()
        .background(Color.black)
        .onAppear { stage.start() }
        .onDisappear { stage.stop() }
    }
}
