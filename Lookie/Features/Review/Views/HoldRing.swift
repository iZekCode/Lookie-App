//
//  HoldRing.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The ring that fills while an open hand rests on a button.
struct HoldRing: View {
    let progress: Double
    var tint: Color = .white

    var body: some View {
        Circle()
            .trim(from: 0, to: progress)
            .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .frame(width: 40, height: 40)
            .allowsHitTesting(false)
    }
}

#Preview {
    HoldRing(progress: 0.6).padding().background(.pink)
}
