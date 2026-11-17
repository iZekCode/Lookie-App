//
//  GlassTextField.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A place to type on a glass pane, in black hand-written letters; `scale` turns Figma points into screen points.
struct GlassTextField: View {
    let prompt: LocalizedStringKey
    @Binding var text: String
    var scale: CGFloat = 1

    var body: some View {
        TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.black.opacity(0.45)), axis: .vertical)
            .font(Theme.signFont(size: Theme.FontSize.body * scale))
            .foregroundStyle(.black)
            .lineLimit(3...5)
            .padding(28 * scale)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .glassPanel(cornerRadius: 28 * scale)
            .accessibilityLabel(prompt)
    }
}

#Preview {
    @Previewable @State var text = ""
    GlassTextField(prompt: "Kucing tidur, roket, rumah…", text: $text)
        .frame(width: 600)
        .padding(60)
        .background(.cyan)
}
