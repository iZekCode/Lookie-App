//
//  ReviewView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import SwiftUI

// The review page from Figma: the painting hangs in a light wooden frame on a blurred gallery wall under the "Hasil Karyamu!" sign, its paint on a springy sheet to grab and let go inside the frame. A tap shows the back arrow (paint more), "Hapus" and "Simpan"; another tap or 5 seconds hides them. The one-painting page in the gallery leaves "Simpan" out.
struct ReviewView: View {
    let stage: ReviewStage
    let relay: HandFrameRelay
    let audio: GrooveEngine
    var showsSave = true
    var removeIsDisabled = false
    let askToRemove: () -> Void

    @State private var frames: [String: CGRect] = [:]
    @State private var reveal = ButtonReveal()

    private static let space = "review"
    private static let figmaWidth: CGFloat = 1561

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / Self.figmaWidth
            let shown = reveal.hidesAt != nil
            let picture = pictureRect(scale: scale)
            ZStack(alignment: .topLeading) {
                Image("reviewBackground")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .blur(radius: 5.4 * scale, opaque: true)
                    .clipped()
                    .contentShape(Rectangle())
                    .onTapGesture { reveal.tap(at: Date()) }

                frame(around: picture)
                sheet(in: picture, size: proxy.size)

                TitleSign(title: "Hasil Karyamu!", scale: scale)
                    .frame(maxWidth: .infinity)
                    .offset(y: 3 * scale)
                    .allowsHitTesting(false)

                controls(scale: scale)
                    .revealed(shown)
                    .opacity(stage.flow.canChoose || stage.flow.isBusy ? 1 : 0.4)

                if stage.flow.step == .failed {
                    Text("Belum berhasil. Coba lagi ya!")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.9), in: Capsule())
                        .padding(.bottom, 28 * scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .allowsHitTesting(false)
                }

                ForEach(stage.cursors) { cursor in
                    HandCursor(fist: cursor.fist)
                        .position(x: CGFloat(cursor.position.x) * proxy.size.width,
                                  y: CGFloat(cursor.position.y) * proxy.size.height)
                        .allowsHitTesting(false)
                }
            }
            .coordinateSpace(.named(Self.space))
            .hidesButtonsInTime($reveal)
            .onAppear {
                layout(picture: picture, size: proxy.size)
                updateTargets(size: proxy.size, shown: shown)
            }
            .onChange(of: picture) { _, picture in layout(picture: picture, size: proxy.size) }
            .onChange(of: proxy.size) { _, size in updateTargets(size: size, shown: shown) }
            .onChange(of: frames) { _, _ in updateTargets(size: proxy.size, shown: shown) }
            .onChange(of: shown) { _, shown in updateTargets(size: proxy.size, shown: shown) }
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

    // Where the painting sits inside the frame: the frame is 1172 Figma points wide, a little below the middle, whether the buttons show or not.
    private func pictureRect(scale: CGFloat) -> CGRect {
        let width = 1172 * scale
        let height = width * FigureFrameShape.aspect
        let center = CGPoint(x: (Self.figmaWidth / 2 + 0.5) * scale, y: 569 * scale)
        let frame = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
        let area = FigureFrameShape.pictureArea
        return CGRect(x: frame.minX + width * area.minX, y: frame.minY + height * area.minY,
                      width: width * area.width, height: height * area.height)
    }

    // The light wooden frame drawn around the picture area.
    private func frame(around picture: CGRect) -> some View {
        let area = FigureFrameShape.pictureArea
        let width = picture.width / area.width
        let height = picture.height / area.height
        return Image("galleryFrame")
            .resizable()
            .frame(width: width, height: height)
            .shadow(color: .black.opacity(0.25), radius: 5.333, x: 6.667, y: 6.667)
            .offset(x: picture.minX - width * area.minX, y: picture.minY - height * area.minY)
            .allowsHitTesting(false)
    }

    // The 3D canvas and its springy paint, cut at the inner edge of the frame; a drag pulls the sheet and a quick tap shows or hides the buttons.
    private func sheet(in picture: CGRect, size: CGSize) -> some View {
        SceneView(scene: stage.scene, pointOfView: stage.cameraNode, options: [.rendersContinuously],
                  antialiasingMode: .multisampling4X)
            .frame(width: picture.width, height: picture.height)
            .clipped()
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
                .onChanged { drag in stage.pointer = uv(drag.location, in: size) }
                .onEnded { _ in stage.pointer = nil })
            .simultaneousGesture(TapGesture().onEnded { reveal.tap(at: Date()) })
            .offset(x: picture.minX, y: picture.minY)
    }

    // The wooden arrow top left (paint more), and "Hapus" and "Simpan" top right; the buttons draw themselves at their Figma sizes.
    private func controls(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            tracked(.again) {
                WoodBackButton(scale: scale) {
                    reveal.hide()
                    stage.choose(.again)
                }
            }
            .padding(.leading, 28 * scale)
            .padding(.top, 28 * scale)

            HStack(spacing: 11.6 * scale) {
                PaperButton(title: "Hapus", scale: scale) {
                    reveal.hide()
                    askToRemove()
                }
                .disabled(removeIsDisabled)
                if showsSave {
                    tracked(.save) {
                        PaperButton(title: stage.flow.isBusy ? "Menyimpan…" : "Simpan", scale: scale) { stage.choose(.save) }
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

    // An open hand can only rest on the buttons while they show.
    private func updateTargets(size: CGSize, shown: Bool) {
        guard size.width > 0, size.height > 0, shown else {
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
    ReviewView(stage: stage, relay: HandFrameRelay(), audio: GrooveEngine(), askToRemove: {})
}
