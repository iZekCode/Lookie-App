//
//  GlassSlider.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// A slider for the settings board: a soft grey track that fills slate blue up to a round white knob, big enough for a small finger.
struct GlassSlider: View {
    @Binding var value: Float
    let range: ClosedRange<Float>
    var scale: CGFloat = 1
    var label: LocalizedStringKey = ""

    var body: some View {
        GeometryReader { proxy in
            let knob = 50 * scale
            let travel = max(proxy.size.width - knob, 1)
            let fraction = CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
            ZStack(alignment: .leading) {
                Capsule().fill(Color(red: 0.78, green: 0.81, blue: 0.85)).frame(height: 22 * scale)
                Capsule().fill(Color(red: 0.47, green: 0.55, blue: 0.69)).frame(width: knob / 2 + fraction * travel, height: 22 * scale)
                Circle()
                    .fill(.white)
                    .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 0, y: 2 * scale)
                    .frame(width: knob, height: knob)
                    .offset(x: fraction * travel)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let position = min(max((drag.location.x - knob / 2) / travel, 0), 1)
                value = range.lowerBound + Float(position) * (range.upperBound - range.lowerBound)
            })
        }
        .frame(height: max(60 * scale, Theme.minTap))
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue("\(Int(((value - range.lowerBound) / (range.upperBound - range.lowerBound) * 100).rounded())) persen")
        .accessibilityAdjustableAction { direction in
            let step = (range.upperBound - range.lowerBound) / 10
            switch direction {
            case .increment: value = min(value + step, range.upperBound)
            case .decrement: value = max(value - step, range.lowerBound)
            @unknown default: break
            }
        }
    }
}

#Preview {
    @Previewable @State var value: Float = 0.3
    GlassSlider(value: $value, range: 0...1)
        .frame(width: 400)
        .padding()
        .background(.white)
}
