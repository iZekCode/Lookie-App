//
//  TemplateChooseView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Second step of the picker: today's star picture big on the wall with a "Mulai melukis" button, and below it two grids of frames, the ones the child made (with "Buat Sendiri") and the built-in ones; drag up and down to scroll the frames, touch one to preview it; touching the big picture starts painting, like the button. Sizes follow the 1561-point wide screen.
struct TemplateChooseView: View {
    let stage: WallStage
    // The pictures the child made with "Buat Sendiri", then the built-in ones.
    let made: [TemplateDesign]
    let designs: [TemplateDesign]
    let quest: TemplateDesign
    let onStart: (TemplateDesign) -> Void
    let onPreview: (TemplateDesign) -> Void
    // Opens "Buat Sendiri" from the "+" slot, the first cell of the grid.
    var onCreate: (() -> Void)?

    @Environment(\.onButtonPress) private var onButtonPress
    @State private var shown: Set<String> = []
    @State private var dragging = false
    @State private var lastY: CGFloat = 0

    private var grid: [TemplateDesign] { designs.filter { $0.id != quest.id } }

    private var layout: TemplateWallLayout {
        TemplateWallLayout(madeCount: made.count, designCount: grid.count, hasCreate: onCreate != nil)
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let scale = size.width / 1561
            ZStack(alignment: .topLeading) {
                scroller(size: size)
                TrackpadScrollView(onScroll: { stage.dragged(by: $0) }, onEnd: { stage.released(velocity: $0) })
                accessibility(size: size)
                badge(size: size, scale: scale)
                GlassButton(title: "Mulai melukis", width: 280 * scale,
                            height: Self.startHeight * scale) { onStart(quest) }
                    .accessibilityHint(Text("Tantangan hari ini: \(quest.title)"))
                    .position(startButton(size: size, scale: scale))
                if let madeLabelY = layout.madeLabelY {
                    sectionTitle("Buatanmu", wallY: madeLabelY, size: size, scale: scale)
                }
                sectionTitle("Coba Template Lainnya", wallY: layout.gridLabelY, size: size, scale: scale)
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .clipped()
        }
        .onAppear {
            stage.show(layout.cells.map(\.frame), scrollLimit: layout.scrollLimit(visibleHeight: stage.visibleHeight))
            refreshPictures()
        }
        .onChange(of: stage.offset) { _, _ in refreshPictures() }
    }

    private func at(_ x: Float, _ y: Float, size: CGSize) -> CGPoint {
        let uv = stage.point(x: x, y: y)
        return CGPoint(x: uv.x * size.width, y: uv.y * size.height)
    }

    // A title above a grid starts where the grid does.
    private func sectionTitle(_ title: LocalizedStringKey, wallY: Float, size: CGSize, scale: CGFloat) -> some View {
        let left = at(layout.gridLabelLeftX, 0, size: size).x
        return PageTitle(title: title, scale: scale)
            .frame(width: size.width, alignment: .leading)
            .padding(.leading, left)
            .position(x: (size.width + left) / 2, y: at(0, wallY, size: size).y)
    }

    // The start button hangs from the right edge of the big picture.
    private static let startHeight: CGFloat = 110

    private func startButton(size: CGSize, scale: CGFloat) -> CGPoint {
        CGPoint(x: at(layout.heroButtonRightX, 0, size: size).x - 280 * scale / 2,
                y: at(0, layout.heroLabelY, size: size).y + (Self.startHeight - PaperButton.wideSize.height) * scale / 2)
    }

    private func pixels(_ id: String, size: CGSize) -> CGRect {
        let uv = stage.rect(of: id)
        return CGRect(x: uv.minX * size.width, y: uv.minY * size.height, width: uv.width * size.width, height: uv.height * size.height)
    }

    private func badge(size: CGSize, scale: CGFloat) -> some View {
        let hero = pixels("hero", size: size)
        return Image(decorative: "questBadge")
            .resizable()
            .scaledToFit()
            .frame(width: 120 * scale)
            .position(x: hero.minX + 20 * scale, y: hero.minY + 15 * scale)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: Touch

    // A finger anywhere on the wall scrolls it (so do two fingers on a trackpad, see TrackpadScrollView); a touch that hardly moves is a tap on the frame under it.
    private func scroller(size: CGSize) -> some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    if !dragging, abs(drag.translation.height) > 8 {
                        dragging = true
                        lastY = drag.translation.height
                    }
                    guard dragging else { return }
                    stage.dragged(by: lastY - drag.translation.height)
                    lastY = drag.translation.height
                }
                .onEnded { drag in
                    if dragging {
                        stage.released(velocity: -drag.velocity.height)
                    } else if abs(drag.translation.width) < 8 {
                        tap(CGPoint(x: drag.location.x / size.width, y: drag.location.y / size.height))
                    }
                    dragging = false
                })
    }

    private func tap(_ point: CGPoint) {
        guard let id = stage.id(at: point) else { return }
        activate(id)
    }

    private func activate(_ id: String) {
        switch id {
        case "hero":
            onButtonPress()
            onStart(quest)
        case "create":
            onButtonPress()
            onCreate?()
        case _ where id.hasPrefix("made-"):
            if let index = Int(id.dropFirst("made-".count)), made.indices.contains(index) {
                onButtonPress()
                onPreview(made[index])
            }
        case _ where id.hasPrefix("design-"):
            if let index = Int(id.dropFirst("design-".count)), grid.indices.contains(index) {
                onButtonPress()
                onPreview(grid[index])
            }
        default:
            break
        }
    }

    // The frames are drawn by SceneKit, so VoiceOver gets invisible buttons on the ones in view.
    private func accessibility(size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(layout.cells.filter { $0.kind != .hero }, id: \.frame.id) { cell in
                let rect = pixels(cell.frame.id, size: size)
                if rect.intersects(CGRect(origin: .zero, size: size)) {
                    Color.clear
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .accessibilityElement()
                        .accessibilityLabel(label(of: cell))
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { activate(cell.frame.id) }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .contain)
        .accessibilityScrollAction { edge in
            let step = size.height * 0.6
            switch edge {
            case .bottom: stage.dragged(by: step)
            case .top: stage.dragged(by: -step)
            default: return
            }
            stage.released(velocity: 0)
            refreshPictures()
        }
    }

    private func label(of cell: TemplateWallLayout.Cell) -> LocalizedStringKey {
        switch cell.kind {
        case .made(let index): LocalizedStringKey(made[index].title)
        case .design(let index): LocalizedStringKey(grid[index].title)
        default: "Buat Sendiri"
        }
    }

    // MARK: Pictures

    // Only the frames near the screen hold a picture; the others go back to blank paper, so a long list stays light.
    private func refreshPictures() {
        var now: Set<String> = []
        for cell in layout.cells {
            let rect = stage.rect(of: cell.frame.id)
            guard rect.maxY > -0.8, rect.minY < 1.8 else { continue }
            now.insert(cell.frame.id)
            guard !shown.contains(cell.frame.id) else { continue }
            switch cell.kind {
            case .hero: stage.setPaper(id: cell.frame.id, image: SketchTexture.image(for: quest))
            case .create: stage.setPaper(id: cell.frame.id, image: SketchTexture.createCard())
            case .made(let index): stage.setPaper(id: cell.frame.id, image: SketchTexture.image(for: made[index]))
            case .design(let index): stage.setPaper(id: cell.frame.id, image: SketchTexture.image(for: grid[index]))
            }
        }
        for id in shown.subtracting(now) { stage.setPaper(id: id, image: nil) }
        shown = now
    }
}

#Preview(traits: .landscapeLeft) {
    WallBackground(clock: RoomClock(), loader: AppServices.shared.galleryRoom) { stage in
        TemplateChooseView(stage: stage, made: [], designs: TemplateCatalog.all, quest: TemplateCatalog.all[0], onStart: { _ in }, onPreview: { _ in }, onCreate: {})
    }
}
