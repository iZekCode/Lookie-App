//
//  ReviewView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The review page: the painting hangs in the gallery's wooden frame on the baked gallery wall under a glass "Hasil Karyamu!" title, its paint on a springy sheet to grab and let go inside the frame. The back arrow (paint more), "Hapus" and "Simpan" always show. The one-painting page in the gallery leaves "Simpan" out.
struct ReviewView: View {
    let stage: ReviewStage
    let relay: HandFrameRelay
    let audio: GrooveEngine
    let clock: RoomClock
    let loader: GalleryRoomLoader
    var showsSave = true
    var removeIsDisabled = false
    let askToRemove: () -> Void

    @State private var frames: [String: CGRect] = [:]

    private static let space = "review"
    private static let figmaWidth: CGFloat = 1561

    var body: some View {
        WallBackground(clock: clock, loader: loader) { wall in
            GeometryReader { proxy in
                let scale = proxy.size.width / Self.figmaWidth
                let uv = wall.paperRect(of: ReviewWallLayout.frame.id)
                let picture = CGRect(x: uv.minX * proxy.size.width, y: uv.minY * proxy.size.height,
                                     width: uv.width * proxy.size.width, height: uv.height * proxy.size.height)
                ZStack(alignment: .topLeading) {
                    sheet(in: picture, size: proxy.size)

                    PageTitle(title: "Hasil Karyamu!", scale: scale)
                        .padding(.top, 24 * scale)
                        .frame(maxWidth: .infinity)
                        .allowsHitTesting(false)

                    controls(scale: scale)
                        .opacity(stage.flow.canChoose || stage.flow.isBusy ? 1 : 0.4)

                    if stage.flow.step == .failed {
                        Text("Belum berhasil. Coba lagi ya!")
                            .scaledFont(size: 24, weight: .heavy, design: .rounded)
                            .foregroundStyle(.black)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                            .glassSurface(in: Capsule(), reacts: false)
                            .padding(.bottom, 28 * scale)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                            .allowsHitTesting(false)
                            .onAppear { AccessibilityNotification.Announcement("Belum berhasil. Coba lagi ya!").post() }
                    }

                    ForEach(stage.cursors) { cursor in
                        HandCursor(fist: cursor.fist)
                            .position(x: CGFloat(cursor.position.x) * proxy.size.width,
                                      y: CGFloat(cursor.position.y) * proxy.size.height)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .coordinateSpace(.named(Self.space))
                .onAppear {
                    wall.show([ReviewWallLayout.frame])
                    layout(picture: picture, size: proxy.size)
                    updateTargets(size: proxy.size)
                }
                .onChange(of: picture) { _, picture in layout(picture: picture, size: proxy.size) }
                .onChange(of: proxy.size) { _, size in updateTargets(size: size) }
                .onChange(of: frames) { _, _ in updateTargets(size: proxy.size) }
            }
        }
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

    // The 3D canvas and its springy paint, cut at the inner edge of the frame; a drag pulls the sheet.
    private func sheet(in picture: CGRect, size: CGSize) -> some View {
        SceneView(scene: stage.scene, pointOfView: stage.cameraNode, options: [.rendersContinuously],
                  antialiasingMode: .multisampling4X)
            .frame(width: picture.width, height: picture.height)
            .clipped()
            .accessibilityElement()
            .accessibilityLabel("Hasil lukisanmu")
            .accessibilityAddTraits(.isImage)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
                .onChanged { drag in stage.pointer = uv(drag.location, in: size) }
                .onEnded { _ in stage.pointer = nil })
            .offset(x: picture.minX, y: picture.minY)
    }

    // The glass arrow top left (paint more), and "Hapus" and "Simpan" top right.
    private func controls(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            tracked(.again) {
                GlassIconButton(symbol: "chevron.backward", label: "Kembali") { stage.choose(.again) }
            }
            .padding(.leading, 28 * scale)
            .padding(.top, 28 * scale)

            HStack(spacing: 16 * scale) {
                GlassButton(title: "Hapus", width: 240 * scale, action: askToRemove)
                    .disabled(removeIsDisabled)
                if showsSave {
                    tracked(.save) {
                        GlassButton(title: stage.flow.isBusy ? "Menyimpan…" : "Simpan", width: 240 * scale) { stage.choose(.save) }
                    }
                }
            }
            .padding(.trailing, 28 * scale)
            .padding(.top, 28 * scale)
            .frame(maxWidth: .infinity, alignment: .topTrailing)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func layout(picture: CGRect, size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        stage.layout(size: picture.size,
                     viewport: CGRect(x: picture.minX / size.width, y: picture.minY / size.height,
                                      width: picture.width / size.width, height: picture.height / size.height))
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

    // The places an open hand can rest to press a button.
    private func updateTargets(size: CGSize) {
        guard size.width > 0, size.height > 0 else {
            stage.targets = []
            return
        }
        stage.targets = frames.map { id, frame in
            HoverTarget(id: id, frame: CGRect(x: frame.minX / size.width, y: frame.minY / size.height,
                                              width: frame.width / size.width, height: frame.height / size.height))
        }
    }
}

#Preview(traits: .landscapeLeft) {
    let store = LocalGalleryStore(folder: FileManager.default.temporaryDirectory.appending(path: "review-preview"))
    let stage = ReviewStage(draft: .sample(), saver: ReviewSaver(gallery: store, stats: store, layers: store))
    ReviewView(stage: stage, relay: HandFrameRelay(), audio: GrooveEngine(), clock: RoomClock(),
               loader: AppServices.shared.galleryRoom, askToRemove: {})
}
