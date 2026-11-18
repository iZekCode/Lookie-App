//
//  GlassPanel.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

extension View {
    func glassPanel(cornerRadius: CGFloat = 38) -> some View {
        glassSurface(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), milk: 0.18, reacts: false)
    }
}

#Preview {
    Text("Halo")
        .foregroundStyle(.black)
        .padding(40)
        .glassPanel()
        .padding(60)
        .background(.cyan)
}
