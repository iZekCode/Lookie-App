//
//  ReviewView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The review page: the finished painting on a springy sheet to grab and let go, then save it or paint again.
struct ReviewView: View {
    let stage: ReviewStage
    let relay: HandFrameRelay
    let audio: GrooveEngine

    @State private var frames: [String: CGRect] = [:]

    private static let space = "review"

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SceneView(scene: stage.scene, pointOfView: stage.cameraNode, options: [.rendersContinuously],
                          antialiasingMode: .multisampling4X)
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
                        .onChanged { drag in stage.pointer = uv(drag.location, in: proxy.size) }
                        .onEnded { _ in stage.pointer = nil })

                VStack(spacing: 14) {
                    Text("✊ Genggam lukisanmu!")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink.opacity(0.7))
                    if stage.canReplay {
                        button(.replay, "Lihat prosesnya", "play.fill", Theme.report)
                    }
                    Spacer()
                    if stage.flow.step == .failed {
                        Text("Belum berhasil. Coba lagi ya!")
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.9), in: Capsule())
                    }
                    HStack(spacing: 24) {
                        button(.again, "Lagi", "paintbrush.pointed.fill", Theme.gallery)
                        button(.save, stage.flow.isBusy ? "Menyimpan…" : "Simpan", "square.and.arrow.down.fill", Theme.paint)
                    }
                }
                .padding(24)
                .opacity(stage.flow.canChoose || stage.flow.isBusy ? 1 : 0.4)

                if let replay = stage.replay {
                    TimelapseView(stage: replay).transition(.opacity)
                }

                ForEach(stage.cursors) { cursor in
                    HandCursor(fist: cursor.fist)
                        .position(x: CGFloat(cursor.position.x) * proxy.size.width,
                                  y: CGFloat(cursor.position.y) * proxy.size.height)
                        .allowsHitTesting(false)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: stage.replay == nil)
            .coordinateSpace(.named(Self.space))
            .onAppear {
                stage.layout(size: proxy.size)
                updateTargets(size: proxy.size)
            }
            .onChange(of: proxy.size) { _, size in
                stage.layout(size: size)
                updateTargets(size: size)
            }
            .onChange(of: frames) { _, _ in updateTargets(size: proxy.size) }
        }
        .ignoresSafeArea()
        .onAppear {
            audio.start()
            audio.setTune(.silly)
            let stage = stage
            relay.listen(owner: stage) { frame in stage.ingest(frame) }
            stage.start()
        }
        .onDisappear {
            audio.setTune(.groove)
            relay.stopListening(owner: stage)
            stage.stop()
        }
    }

    private func button(_ choice: ReviewChoice, _ title: LocalizedStringKey, _ symbol: String, _ tint: Color) -> some View {
        let progress = stage.dwell?.id == choice.rawValue ? stage.dwell?.progress ?? 0 : 0
        return DwellButton(title: title, symbol: symbol, tint: tint, progress: progress) { stage.choose(choice) }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { frames[choice.rawValue] = $0 }
            .onDisappear { frames[choice.rawValue] = nil }
    }

    private func uv(_ point: CGPoint, in size: CGSize) -> SIMD2<Float> {
        SIMD2(Float(point.x / max(size.width, 1)), Float(point.y / max(size.height, 1)))
    }

    private func updateTargets(size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        stage.targets = frames.map { id, frame in
            HoverTarget(id: id, frame: CGRect(x: frame.minX / size.width, y: frame.minY / size.height,
                                              width: frame.width / size.width, height: frame.height / size.height))
        }
    }
}

#Preview(traits: .landscapeLeft) {
    let store = LocalGalleryStore(folder: FileManager.default.temporaryDirectory.appending(path: "review-preview"))
    let stage = ReviewStage(draft: .sample(), saver: ReviewSaver(gallery: store, stats: store, layers: store))
    ReviewView(stage: stage, relay: HandFrameRelay(), audio: GrooveEngine())
}
