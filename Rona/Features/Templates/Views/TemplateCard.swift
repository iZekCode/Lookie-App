//
//  TemplateCard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// One big tap target on the picker: a picture with its name, or the free canvas.
struct TemplateCard: View {
    enum Style { case tile, quest, free }

    let title: String
    let style: Style
    var design: TemplateDesign?
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.bigRadius, style: .continuous)
        Button(action: action) {
            VStack(spacing: 8) {
                picture
                Text(title)
                    .font(.system(size: style == .tile ? 22 : 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(16)
            .frame(width: style == .tile ? 190 : 260, height: style == .tile ? 190 : 260)
            .background(.white.opacity(0.92), in: shape)
            .overlay(shape.stroke(border, style: StrokeStyle(lineWidth: style == .quest ? 8 : 4, dash: style == .free ? [14, 10] : [])))
            .overlay(alignment: .topTrailing) { badge }
            .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    @ViewBuilder private var picture: some View {
        if let design {
            TemplateSketchView(design: design)
        } else {
            Image(systemName: "paintbrush.pointed.fill")
                .font(.system(size: 80, weight: .bold))
                .foregroundStyle(Theme.paint.gradient)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private var badge: some View {
        if style == .quest {
            Image(systemName: "star.fill")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.yellow)
                .padding(10)
                .background(.white, in: Circle())
                .overlay(Circle().stroke(Color.orange, lineWidth: 3))
                .offset(x: 10, y: -10)
        }
    }

    private var border: Color {
        switch style {
        case .tile: Theme.ink.opacity(0.15)
        case .quest: .orange
        case .free: Theme.paint
        }
    }
}
