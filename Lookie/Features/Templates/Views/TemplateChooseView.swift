//
//  TemplateChooseView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Second step of the picker: today's star picture big in the gallery's wooden frame with a "Mulai melukis" sign, and the other pictures in a grid below; tapping one of those asks the page to show a preview. Sizes follow the Figma frame, 1561 points wide.
struct TemplateChooseView: View {
    let scale: CGFloat
    let designs: [TemplateDesign]
    let quest: TemplateDesign
    let onStart: (TemplateDesign) -> Void
    let onPreview: (TemplateDesign) -> Void
    // Opens "Buat Sendiri" from the "+" slot, the first cell of the grid.
    var onCreate: (() -> Void)?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Color.clear.frame(height: 165 * scale)
                hero
                Text("Coba Template Lainnya")
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50 * scale, alignment: .leading)
                    .padding(.top, 40 * scale)
                    .padding(.bottom, 39 * scale)
                    .padding(.leading, 108 * scale)
                grid
            }
            .padding(.bottom, 60 * scale)
        }
    }

    private var hero: some View {
        VStack(spacing: 25 * scale) {
            FigureFrame(width: 1000 * scale) {
                TemplateSketchView(design: quest).padding(36 * scale)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LocalizedStringKey(quest.title))
            .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
            .overlay(alignment: .topLeading) {
                Image("questBadge")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120 * scale)
                    .offset(x: -40 * scale, y: -45 * scale)
                    .accessibilityHidden(true)
            }
            HStack {
                Spacer(minLength: 0)
                PaperButton(title: "Mulai melukis", scale: scale, wide: true) { onStart(quest) }
            }
            .frame(width: 1000 * scale)
        }
    }

    private var grid: some View {
        let columns = Array(repeating: GridItem(.fixed(434.667 * scale), spacing: 32 * scale), count: 3)
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 32 * scale) {
            if let onCreate {
                Button(action: onCreate) {
                    FigureFrame(width: 434.667 * scale) {
                        VStack(spacing: 8 * scale) {
                            Image(systemName: "plus").font(.system(size: 90 * scale, weight: .bold))
                            Text("Buat Sendiri").font(Theme.signFont(size: Theme.FontSize.body * scale))
                        }
                        .foregroundStyle(Theme.ink.opacity(0.6))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .shadow(color: .black.opacity(0.25), radius: 5.333 * scale, x: 6.667 * scale, y: 6.667 * scale)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.tapSound)
                .accessibilityLabel("Buat Sendiri")
            }
            ForEach(designs.filter { $0.id != quest.id }) { design in
                Button { onPreview(design) } label: {
                    FigureFrame(width: 434.667 * scale) {
                        TemplateSketchView(design: design).padding(16 * scale)
                    }
                    .shadow(color: .black.opacity(0.25), radius: 5.333 * scale, x: 6.667 * scale, y: 6.667 * scale)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.tapSound)
                .accessibilityLabel(LocalizedStringKey(design.title))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 108 * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    GeometryReader { proxy in
        ZStack {
            WallBackdrop(size: proxy.size, showsFloor: false)
            TemplateChooseView(scale: proxy.size.width / 1561, designs: TemplateCatalog.all, quest: TemplateCatalog.all[0], onStart: { _ in }, onPreview: { _ in })
        }
    }
}
