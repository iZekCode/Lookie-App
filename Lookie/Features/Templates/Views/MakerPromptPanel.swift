//
//  MakerPromptPanel.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI

// The glass box of the "Buat Sendiri" photo step: a heading, a big place to type, and a glass button under it as big as "Hapus"; `width` makes it wider for the writing step. Sizes are Figma points of the 1338-point wide frame, and `scale` turns them into screen points.
struct MakerPromptPanel: View {
    let title: LocalizedStringKey
    let prompt: LocalizedStringKey
    @Binding var text: String
    let scale: CGFloat
    let buttonTitle: LocalizedStringKey
    let action: () -> Void
    var width: CGFloat = 570.056
    var isEnabled = true

    @FocusState private var typing: Bool

    static var height: CGFloat { 450 }

    private static var radius: CGFloat { 29.807 }
    // The same size as "Hapus" on the review page: 240 points of its 1561-point frame, in points of this 1338-point frame.
    private static var buttonWidth: CGFloat { 240 * 1338 / 1561 }
    private static var titleInk: Color { Color(red: 0.169, green: 0.188, blue: 0.169) }
    private static var promptInk: Color { Color(red: 0.388, green: 0.412, blue: 0.369) }

    var body: some View {
        VStack(spacing: 20.492 * scale) {
            Text(title)
                .font(Theme.signFont(size: 37.259 * scale))
                .foregroundStyle(Self.titleInk)
                .boldened(Self.titleInk, by: 1.2 * scale)
                .accessibilityAddTraits(.isHeader)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(height: 47 * scale)
            field
            GlassButton(title: buttonTitle, width: Self.buttonWidth * scale, action: action)
                .disabled(!isEnabled)
                .opacity(isEnabled ? 1 : 0.5)
        }
        .padding(.horizontal, 22.355 * scale)
        .padding(.top, 26.081 * scale)
        .padding(.bottom, 22.355 * scale)
        .frame(width: width * scale, height: Self.height * scale, alignment: .top)
        .background(box)
    }

    private var field: some View {
        let shape = RoundedRectangle(cornerRadius: 18.629 * scale, style: .continuous)
        return TextField("", text: $text, prompt: Text(prompt).foregroundStyle(Self.promptInk), axis: .vertical)
            .font(Theme.signFont(size: 28 * scale))
            .foregroundStyle(Self.titleInk)
            .focused($typing)
            .accessibilityLabel(prompt)
            .padding(.horizontal, 16.766 * scale)
            .padding(.vertical, 15.835 * scale)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.22), in: shape)
            .overlay(shape.strokeBorder(.white.opacity(0.52), lineWidth: 0.931 * scale))
            .contentShape(shape)
            .onTapGesture { typing = true }
            .clipShape(shape)
    }

    private var box: some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius * scale, style: .continuous)
        return shape
            .fill(.white.opacity(0.26))
            .overlay(shape.strokeBorder(.white.opacity(0.65), lineWidth: 0.931 * scale))
            .shadow(color: Color(red: 0.22, green: 0.18, blue: 0.12).opacity(0.13), radius: 29.807 * scale / 2, y: 11.178 * scale)
    }
}

#Preview(traits: .landscapeLeft) {
    @Previewable @State var text = ""
    MakerPromptPanel(title: "Ini gambar apa?", prompt: "Boleh dikosongkan", text: $text, scale: 1,
                     buttonTitle: "Buat", action: {})
        .padding(60)
        .background(.gray)
}
