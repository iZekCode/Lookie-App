//
//  ReviewView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The review page: the painting's process plays first, then the finished painting sits on a springy sheet to grab and let go; the arrow paints more, "Ulangi" plays the process again and "Simpan" saves (the one-painting page in the gallery puts its own sign, "Hapus", where "Simpan" is).
struct ReviewView: View {
    let stage: ReviewStage
    let relay: HandFrameRelay
    let audio: GrooveEngine
    var replacesSave: ReplacementSign?

    @State private var frames: [String: CGRect] = [:]

    // A sign that stands where "Simpan" would, for a page that shows a saved painting and has nothing to save.
    struct ReplacementSign {
        let title: LocalizedStringKey
        var isDisabled = false
        let action: () -> Void
    }

    private static let space = "review"

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SceneView(scene: stage.scene, pointOfView: stage.cameraNode, options: [.rendersContinuously],
                          antialiasingMode: .multisampling4X)
                    .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
                        .onChanged { drag in stage.pointer = uv(drag.location, in: proxy.size) }
                        .onEnded { _ in stage.pointer = nil })

                if let replay = stage.replay {
                    TimelapseView(stage: replay, showsButton: false).id(ObjectIdentifier(replay)).transition(.opacity)
                }

                controls(scale: proxy.size.width / 1561)
                    .opacity(stage.flow.canChoose || stage.flow.isBusy ? 1 : 0.4)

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

    // The wooden arrow top left (paint more), and the "Ulangi" (watch again) and "Simpan" signs along the bottom; the buttons draw themselves at their Figma sizes.
    private func controls(scale: CGFloat) -> some View {
        ZStack {
            tracked(.again) { WoodBackButton(scale: scale) { stage.choose(.again) } }
                .padding(.leading, 28 * scale)
                .padding(.top, 28 * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            VStack(spacing: 14) {
                if stage.flow.step == .failed {
                    Text("Belum berhasil. Coba lagi ya!")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.9), in: Capsule())
                }
                HStack(spacing: 49 * scale) {
                    if stage.canReplay {
                        tracked(.replay) { PaperButton(title: "Ulangi", scale: scale) { stage.choose(.replay) } }
                    }
                    if let sign = replacesSave {
                        PaperButton(title: sign.title, scale: scale, action: sign.action)
                            .disabled(sign.isDisabled)
                    } else {
                        tracked(.save) {
                            PaperButton(title: stage.flow.isBusy ? "Menyimpan…" : "Simpan", scale: scale) { stage.choose(.save) }
                        }
                    }
                }
            }
            .padding(.bottom, 28 * scale)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }

    // Lets an open hand press the button by resting on it: remembers where it is and shows its filling ring.
    private func tracked(_ choice: ReviewChoice, @ViewBuilder _ content: () -> some View) -> some View {
        let progress = stage.dwell?.id == choice.rawValue ? stage.dwell?.progress ?? 0 : 0
        return content()
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { frames[choice.rawValue] = $0 }
            .onDisappear { frames[choice.rawValue] = nil }
            .dwellRing(progress: progress)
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
