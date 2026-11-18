//
//  ReportScrollFade.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// Makes the top and bottom of a scrolling page melt away, so content that is cut off by the edge fades instead of being chopped.
struct ReportScrollFade: ViewModifier {
    static let height: CGFloat = 28
    static let sideRoom: CGFloat = 20

    @Environment(\.reportScale) private var scale

    func body(content: Content) -> some View {
        let fade = Self.height * scale
        content
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: fade * 0.45)
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: fade * 0.45)
                }
            }
            .padding(.top, -fade)
            .padding(.horizontal, -Self.sideRoom * scale)
    }
}

extension View {
    func reportScrollFade() -> some View {
        modifier(ReportScrollFade())
    }
}
