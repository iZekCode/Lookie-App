//
//  BrushArrows.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A ring of arrows that keep sliding in toward a waiting brush, so the child knows where to put a hand.
struct BrushArrows: View {
    let radius: CGFloat
    var count = 6

    var body: some View {
        TimelineView(.animation) { context in
            let phase = CGFloat(context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.1) / 1.1)
            ZStack {
                ForEach(0..<count, id: \.self) { i in
                    let angle = Double(i) / Double(count) * 2 * .pi - .pi / 2
                    let distance = radius * (1.45 - 0.35 * phase)
                    Image(systemName: "arrowshape.right.fill")
                        .font(.system(size: radius * 0.3, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: radius * 0.03)
                        .rotationEffect(.radians(angle + .pi))
                        .offset(x: cos(angle) * distance, y: sin(angle) * distance)
                        .opacity(Double(sin(phase * .pi)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    BrushArrows(radius: 120).frame(width: 400, height: 400).background(.gray)
}
