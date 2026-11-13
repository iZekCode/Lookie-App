//
//  TemplateMakerView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

// PROTOTYPE (branch prototype/custom-template-lab): not production code yet.

import SwiftUI
import PhotosUI
import UIKit

// PROTOTYPE: the "Buat sendiri" step of the picker. Pick a photo, take one, or say what to draw; the picture comes back in the gallery frame, ready to paint. Sizes follow the 1561-point Figma frame.
struct TemplateMakerView: View {
    enum Stage: Equatable {
        case source
        case photo
        case idea
        case working
        case done(TemplateDesign)
        case failed(String)
    }

    let scale: CGFloat
    let onStart: (TemplateDesign) -> Void

    @State private var stage: Stage
    @State private var photo: CGImage?
    @State private var words = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var showsCamera = false
    @State private var job: Task<Void, Never>?

    init(scale: CGFloat, onStart: @escaping (TemplateDesign) -> Void, stage: Stage = .source) {
        self.scale = scale
        self.onStart = onStart
        _stage = State(initialValue: stage)
    }

    var body: some View {
        ZStack {
            switch stage {
            case .source: sources
            case .photo: photoStep
            case .idea: ideaStep
            case .working: working
            case .done(let design): result(design)
            case .failed(let reason): failed(reason)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 170 * scale)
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
        .onDisappear { job?.cancel() }
    }

    // MARK: Choose where the picture comes from

    private var sources: some View {
        HStack(spacing: 60 * scale) {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                slice(symbol: "photo.on.rectangle.angled", title: "Foto")
            }
            .buttonStyle(.tapSound)
            .accessibilityLabel("Foto")
            Button { showsCamera = true } label: { slice(symbol: "camera.fill", title: "Kamera") }
                .buttonStyle(.tapSound)
                .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                .opacity(UIImagePickerController.isSourceTypeAvailable(.camera) ? 1 : 0.5)
                .accessibilityLabel("Kamera")
            Button { stage = .idea } label: { slice(symbol: "text.bubble.fill", title: "Cerita") }
                .buttonStyle(.tapSound)
                .accessibilityLabel("Cerita")
        }
    }

    private func slice(symbol: String, title: LocalizedStringKey) -> some View {
        ZStack {
            Image("woodSliceFree").resizable().frame(width: 400 * scale, height: 503 * scale)
            VStack(spacing: 30 * scale) {
                Image(systemName: symbol)
                    .font(.system(size: 150 * scale, weight: .bold))
                    .foregroundStyle(Theme.signInk)
                Text(title)
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(Theme.signInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .offset(y: -10 * scale)
        }
        .contentShape(Rectangle())
    }

    // MARK: Photo or idea

    private var photoStep: some View {
        HStack(alignment: .center, spacing: 60 * scale) {
            FigureFrame(width: 720 * scale) {
                if let photo {
                    Image(decorative: photo, scale: 1).resizable().scaledToFit()
                }
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
            VStack(alignment: .leading, spacing: 28 * scale) {
                Text("Ini gambar apa?")
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(.white)
                paper(placeholder: "Boleh dikosongkan", width: 560, height: 200)
                HStack(spacing: 24 * scale) {
                    PaperButton(title: "Ganti", scale: scale) { photo = nil; stage = .source }
                    PaperButton(title: "Buat", scale: scale) { make() }
                }
            }
        }
    }

    private var ideaStep: some View {
        VStack(spacing: 36 * scale) {
            Text("Mau gambar apa?")
                .font(Theme.signFont(size: Theme.FontSize.display * scale))
                .foregroundStyle(.white)
            paper(placeholder: "Kucing tidur, roket, rumah…", width: 1000, height: 220)
            PaperButton(title: "Buat gambar", scale: scale, wide: true) { make() }
                .disabled(words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
        }
    }

    private func paper(placeholder: LocalizedStringKey, width: CGFloat, height: CGFloat) -> some View {
        TextField(placeholder, text: $words, axis: .vertical)
            .font(Theme.signFont(size: Theme.FontSize.body * scale))
            .foregroundStyle(Theme.signInk)
            .lineLimit(3...5)
            .padding(28 * scale)
            .frame(width: width * scale, height: height * scale, alignment: .topLeading)
            .background(Theme.sunlight, in: RoundedRectangle(cornerRadius: 18 * scale))
            .overlay(RoundedRectangle(cornerRadius: 18 * scale).stroke(Theme.signInk.opacity(0.35), lineWidth: 4 * scale))
            .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 5 * scale, y: 5 * scale)
    }

    // MARK: Waiting and the answer

    private var working: some View {
        FigureFrame(width: 1000 * scale) {
            VStack(spacing: 30 * scale) {
                TimelineView(.animation) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                    Image("iconPencil")
                        .resizable()
                        .frame(width: 220 * scale, height: 194.6 * scale)
                        .rotationEffect(.degrees(sin(t * 3) * 12))
                        .offset(x: cos(t * 2) * 40 * scale)
                }
                Text("Sedang menggambar…")
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(Theme.signInk)
            }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
        .accessibilityElement(children: .combine)
    }

    private func result(_ design: TemplateDesign) -> some View {
        VStack(spacing: 25 * scale) {
            FigureFrame(width: 1000 * scale) {
                TemplateSketchView(design: design).padding(36 * scale)
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(design.title)
            HStack(spacing: 24 * scale) {
                PaperButton(title: "Ulang", scale: scale) { make() }
                Spacer(minLength: 0)
                PaperButton(title: "Mulai melukis", scale: scale, wide: true) { onStart(design) }
            }
            .frame(width: 1000 * scale)
        }
    }

    private func failed(_ reason: String) -> some View {
        VStack(spacing: 25 * scale) {
            FigureFrame(width: 1000 * scale) {
                VStack(spacing: 20 * scale) {
                    Text("Belum berhasil. Coba lagi ya!")
                        .font(Theme.signFont(size: Theme.FontSize.title * scale))
                        .foregroundStyle(Theme.signInk)
                    #if DEBUG
                    Text(reason).font(.caption).foregroundStyle(.secondary).padding(.horizontal, 40 * scale)
                    #endif
                }
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
            HStack(spacing: 24 * scale) {
                PaperButton(title: "Ganti", scale: scale) { photo = nil; stage = .source }
                Spacer(minLength: 0)
                PaperButton(title: "Coba lagi", scale: scale, wide: true) { make() }
            }
            .frame(width: 1000 * scale)
        }
    }

    // MARK: Actions

    private func use(_ image: UIImage) {
        photo = Self.upright(image)
        stage = .photo
    }

    private func make() {
        let photo = photo
        let words = words
        stage = .working
        job?.cancel()
        job = Task {
            do {
                let design = try await TemplateMaker.make(photo: photo, words: words)
                if !Task.isCancelled { stage = .done(design) }
            } catch {
                if !Task.isCancelled { stage = .failed(error.localizedDescription) }
            }
        }
    }

    // A photo turned the right way up and shrunk to at most 1024 points on its long side.
    private static func upright(_ image: UIImage) -> CGImage? {
        let factor = min(1, 1024 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }.cgImage
    }
}

// PROTOTYPE: the system camera screen, handing back one photo or nil when cancelled.
struct TemplateMakerCamera: UIViewControllerRepresentable {
    let onDone: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onDone: (UIImage?) -> Void
        init(onDone: @escaping (UIImage?) -> Void) { self.onDone = onDone }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onDone(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onDone(nil) }
    }
}

#Preview(traits: .landscapeLeft) {
    GeometryReader { proxy in
        ZStack {
            WallBackdrop(size: proxy.size, showsFloor: false, dim: 0.5)
            TemplateMakerView(scale: proxy.size.width / 1561, onStart: { _ in })
        }
    }
}
