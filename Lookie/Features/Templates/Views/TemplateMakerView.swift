//
//  TemplateMakerView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import SwiftUI
import PhotosUI
import UIKit

// The "Buat Sendiri" step of the picker: pick a photo, take one, or say what to draw; the new picture comes back in a frame on the wall, ready to paint. Sizes follow the 1561-point wide screen.
struct TemplateMakerView: View {
    enum Stage: Equatable {
        case source
        case photo
        case idea
        case working
        case done(CustomTemplate)
        case limit
        case failed(String)
    }

    let wall: WallStage
    let scale: CGFloat
    let generator: any TemplateGenerator
    let library: TemplateLibrary
    let onStart: (TemplateDesign) -> Void

    @State private var stage: Stage
    @State private var photo: CGImage?
    @State private var words = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var showsCamera = false
    @State private var job: Task<Void, Never>?

    init(wall: WallStage, scale: CGFloat, generator: any TemplateGenerator, library: TemplateLibrary,
         onStart: @escaping (TemplateDesign) -> Void, stage: Stage = .source) {
        self.wall = wall
        self.scale = scale
        self.generator = generator
        self.library = library
        self.onStart = onStart
        _stage = State(initialValue: stage)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                switch stage {
                case .source: sources(proxy.size)
                case .photo: photoStep(proxy.size)
                case .idea: ideaStep(proxy.size)
                case .working: working(proxy.size)
                case .done(let template): result(template, proxy.size)
                case .limit: message("Hari ini sudah cukup. Besok lagi ya!", detail: nil, proxy.size)
                case .failed(let reason): message("Belum berhasil. Coba lagi ya!", detail: reason, proxy.size)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .animation(.easeInOut(duration: 0.25), value: stage)
        .fullScreenCover(isPresented: $showsCamera) {
            TemplateMakerCamera { image in
                showsCamera = false
                if let image { use(image) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) { use(image) }
                pickerItem = nil
            }
        }
        .onAppear(perform: hangFrames)
        .onChange(of: stage) { _, _ in hangFrames() }
        .onDisappear { job?.cancel() }
    }

    // Hangs the frames this step needs and puts its picture on the paper.
    private func hangFrames() {
        switch stage {
        case .source:
            wall.show(TemplateMakerLayout.sources)
        case .photo:
            wall.show([TemplateMakerLayout.beside])
            if let photo { wall.setPaper(id: "big", image: SketchTexture.photoCard(photo)) }
        case .idea:
            wall.show([])
        case .working, .limit, .failed:
            wall.show([TemplateMakerLayout.centered])
        case .done(let template):
            wall.show([TemplateMakerLayout.centered])
            if let design = TemplateDesign(custom: template) { wall.setPaper(id: "big", image: SketchTexture.image(for: design)) }
        }
    }

    // MARK: Where things are

    private func pixels(_ id: String, _ size: CGSize) -> CGRect {
        let uv = wall.rect(of: id)
        return CGRect(x: uv.minX * size.width, y: uv.minY * size.height, width: uv.width * size.width, height: uv.height * size.height)
    }

    private func at(_ x: Float, _ y: Float, _ size: CGSize) -> CGPoint {
        let uv = wall.point(x: x, y: y)
        return CGPoint(x: uv.x * size.width, y: uv.y * size.height)
    }

    // Where the buttons under the big centred frame sit, a little below its bottom edge.
    private func underFrame(_ x: Float, _ size: CGSize) -> CGPoint {
        let frame = TemplateMakerLayout.centered
        return at(x, frame.center.y - frame.size.y / 2 - 0.55, size)
    }

    private func black(_ text: LocalizedStringKey, size: CGFloat) -> some View {
        Text(text)
            .font(Theme.signFont(size: size))
            .foregroundStyle(.black)
            .boldened(.black, by: 1.2 * scale)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.5)
    }

    // MARK: Choose where the picture comes from

    private func sources(_ size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                sourceLabel("photo", symbol: "photo.on.rectangle.angled", title: "Foto", size: size)
            }
            .buttonStyle(.tapSound)
            .accessibilityLabel("Foto")
            .position(center("photo", size))
            Button { showsCamera = true } label: { sourceLabel("camera", symbol: "camera.fill", title: "Kamera", size: size) }
                .buttonStyle(.tapSound)
                .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                .opacity(UIImagePickerController.isSourceTypeAvailable(.camera) ? 1 : 0.5)
                .accessibilityLabel("Kamera")
                .position(center("camera", size))
            Button { stage = .idea } label: { sourceLabel("idea", symbol: "text.bubble.fill", title: "Cerita", size: size) }
                .buttonStyle(.tapSound)
                .accessibilityLabel("Cerita")
                .position(center("idea", size))
        }
    }

    private func center(_ id: String, _ size: CGSize) -> CGPoint {
        let rect = pixels(id, size)
        return CGPoint(x: rect.midX, y: rect.midY)
    }

    private func sourceLabel(_ id: String, symbol: String, title: LocalizedStringKey, size: CGSize) -> some View {
        let rect = pixels(id, size)
        return VStack(spacing: rect.width * 0.1) {
            Image(systemName: symbol)
                .font(.system(size: rect.width * 0.42, weight: .bold))
                .foregroundStyle(.black)
                .accessibilityHidden(true)
            black(title, size: Theme.FontSize.title * scale)
        }
        .frame(width: rect.width, height: rect.height)
        .contentShape(Rectangle())
    }

    // MARK: Photo or idea

    private func photoStep(_ size: CGSize) -> some View {
        VStack(alignment: .leading, spacing: 28 * scale) {
            black("Ini gambar apa?", size: Theme.FontSize.title * scale)
            GlassTextField(prompt: "Boleh dikosongkan", text: $words, scale: scale)
            HStack(spacing: 24 * scale) {
                GlassButton(title: "Ganti", width: 280 * scale) { photo = nil; stage = .source }
                GlassButton(title: "Buat", width: 280 * scale) { make() }
            }
        }
        .padding(40 * scale)
        .frame(width: 640 * scale)
        .glassPanel(cornerRadius: 48 * scale)
        .position(x: size.width * 0.78, y: size.height * 0.46)
    }

    private func ideaStep(_ size: CGSize) -> some View {
        let empty = words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return VStack(spacing: 36 * scale) {
            black("Mau gambar apa?", size: Theme.FontSize.display * scale)
            GlassTextField(prompt: "Kucing tidur, roket, rumah…", text: $words, scale: scale)
            GlassButton(title: "Buat gambar", width: 280 * scale) { make() }
                .disabled(empty)
                .opacity(empty ? 0.5 : 1)
        }
        .padding(48 * scale)
        .frame(width: 1000 * scale)
        .glassPanel(cornerRadius: 52 * scale)
        .position(x: size.width / 2, y: size.height * 0.48)
    }

    // MARK: Waiting and the answer

    private func onPaper<Content: View>(_ size: CGSize, @ViewBuilder _ content: () -> Content) -> some View {
        let rect = pixels("big", size)
        return content()
            .frame(width: rect.width * 0.9, height: rect.height * 0.9)
            .position(x: rect.midX, y: rect.midY)
    }

    private func working(_ size: CGSize) -> some View {
        onPaper(size) {
            VStack(spacing: 30 * scale) {
                TimelineView(.animation) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                    Image(decorative: "iconPencil")
                        .resizable()
                        .frame(width: 220 * scale, height: 194.6 * scale)
                        .rotationEffect(.degrees(sin(t * 3) * 12))
                        .offset(x: cos(t * 2) * 40 * scale)
                }
                black("Sedang menggambar…", size: Theme.FontSize.title * scale)
            }
        }
        .accessibilityElement(children: .combine)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }

    private func result(_ template: CustomTemplate, _ size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .accessibilityElement()
                .accessibilityLabel(template.title)
                .accessibilityAddTraits(.isImage)
                .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
            GlassButton(title: "Ulang", width: 280 * scale) { make() }
                .position(underFrame(-1.3, size))
            GlassButton(title: "Mulai melukis", width: 280 * scale) { start(template) }
                .position(underFrame(1.3, size))
        }
    }

    private func message(_ text: LocalizedStringKey, detail: String?, _ size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            onPaper(size) {
                VStack(spacing: 20 * scale) {
                    black(text, size: Theme.FontSize.title * scale)
                    #if DEBUG
                    if let detail {
                        Text(detail).font(.caption).foregroundStyle(.black.opacity(0.6)).padding(.horizontal, 40 * scale)
                    }
                    #endif
                }
            }
            GlassButton(title: "Ganti", width: 280 * scale) { photo = nil; stage = .source }
                .position(underFrame(detail != nil ? -1.3 : 0, size))
            if detail != nil {
                GlassButton(title: "Coba lagi", width: 280 * scale) { make() }
                    .position(underFrame(1.3, size))
            }
        }
    }

    // MARK: Actions

    private func use(_ image: UIImage) {
        photo = Self.upright(image)
        stage = .photo
    }

    private func make() {
        let photo = photo.flatMap { UIImage(cgImage: $0).jpegData(compressionQuality: 0.7) }
        let words = words.trimmingCharacters(in: .whitespacesAndNewlines)
        stage = .working
        job?.cancel()
        job = Task {
            do {
                let generated = try await generator.generate(photoJPEG: photo, words: words.isEmpty ? nil : words)
                guard !Task.isCancelled else { return }
                if let template = TemplatePathCleaner.template(from: generated, createdAt: Date()) {
                    stage = .done(template)
                } else {
                    stage = .failed("Nothing drawable in the reply")
                }
            } catch TemplateGeneratorError.limitReached {
                if !Task.isCancelled { stage = .limit }
            } catch {
                if !Task.isCancelled { stage = .failed("\(error)") }
            }
        }
    }

    // Keeps the picture, then opens it on the easel; if keeping fails the child can still paint it now.
    private func start(_ template: CustomTemplate) {
        Task {
            try? await library.add(template)
            if let design = TemplateDesign(custom: template) { onStart(design) }
        }
    }

    // A photo turned the right way up and shrunk to at most 768 pixels on its long side, which is plenty for an outline.
    private static func upright(_ image: UIImage) -> CGImage? {
        let factor = min(1, 768 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }.cgImage
    }
}

#Preview(traits: .landscapeLeft) {
    WallBackground(clock: RoomClock(), loader: AppServices.shared.galleryRoom) { wall in
        TemplateMakerView(wall: wall, scale: 1, generator: PreviewGenerator(),
                          library: TemplateLibrary(repository: LocalTemplateStore()), onStart: { _ in })
    }
}

private struct PreviewGenerator: TemplateGenerator {
    func generate(photoJPEG: Data?, words: String?) async throws -> GeneratedTemplate {
        GeneratedTemplate(title: "Bola", paths: ["M 600 500 C 600 300 1000 300 1000 500 C 1000 700 600 700 600 500 Z"], eyes: [])
    }
}
