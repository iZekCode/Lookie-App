//
//  TemplateChooseView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Second step of the picker: one big framed picture with its short title and a "Pilih" sign, and the other pictures below. Sizes follow the Figma frame, 1561 points wide.
struct TemplateChooseView: View {
    let scale: CGFloat
    let designs: [TemplateDesign]
    @Binding var selected: TemplateDesign
    let onStart: (TemplateDesign) -> Void

    private let topID = "top"

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 165 * scale).id(topID)
                    hero
                    Text("Coba Template Lainnya")
                        .font(Theme.signFont(size: Theme.FontSize.title * scale))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50 * scale, alignment: .leading)
                        .padding(.top, 40 * scale)
                        .padding(.bottom, 39 * scale)
                        .padding(.leading, 108 * scale)
                    grid { design in
                        selected = design
                        withAnimation { reader.scrollTo(topID, anchor: .top) }
                    }
                }
                .padding(.bottom, 60 * scale)
            }
        }
    }

    private var hero: some View {
        VStack(spacing: 25 * scale) {
            TemplateSketchView(design: selected)
                .padding(48 * scale)
                .frame(width: 1000 * scale, height: 651 * scale)
                .background {
                    Rectangle().fill(.white)
                        .shadow(color: .black.opacity(0.25), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
                }
                .overlay(Rectangle().strokeBorder(Color(red: 0.94, green: 0.82, blue: 0.67), lineWidth: 12 * scale))
            HStack {
                Text(LocalizedStringKey(selected.title))
                    .font(Theme.signFont(size: Theme.FontSize.title * scale))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 24 * scale)
                PaperButton(title: "Mulai melukis", scale: scale, wide: true) { onStart(selected) }
            }
            .frame(width: 1000 * scale)
        }
    }

    private func grid(pick: @escaping (TemplateDesign) -> Void) -> some View {
        let columns = Array(repeating: GridItem(.fixed(434.667 * scale), spacing: 32 * scale), count: 3)
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 32 * scale) {
            ForEach(designs.filter { $0.id != selected.id }) { design in
                Button { pick(design) } label: {
                    TemplateSketchView(design: design)
                        .padding(24 * scale)
                        .frame(width: 434.667 * scale, height: 298.667 * scale)
                        .background {
                            Rectangle().fill(.white)
                                .shadow(color: .black.opacity(0.25), radius: 5.333 * scale, x: 6.667 * scale, y: 6.667 * scale)
                        }
                        .overlay(Rectangle().strokeBorder(Color(red: 0.94, green: 0.82, blue: 0.67), lineWidth: 8 * scale))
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
            TreehouseBackdrop()
            TemplateChooseView(scale: proxy.size.width / 1561, designs: TemplateCatalog.all, selected: .constant(TemplateCatalog.all[0]), onStart: { _ in })
        }
    }
}
