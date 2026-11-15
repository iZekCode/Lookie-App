//
//  WoodSlider.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

// A slider for the settings board: a white track that fills orange up to a round blue knob, big enough for a small finger.
struct WoodSlider: View {
    @Binding var value: Float
    let range: ClosedRange<Float>
    var scale: CGFloat = 1
    var label: LocalizedStringKey = ""

    var body: some View {
        GeometryReader { proxy in
            let knob = 34 * scale
            let travel = max(proxy.size.width - knob, 1)
            let fraction = CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
            ZStack(alignment: .leading) {
                Capsule().fill(.white).frame(height: 16 * scale)
                Capsule().fill(Color(red: 1, green: 0.42, blue: 0)).frame(width: knob / 2 + fraction * travel, height: 16 * scale)
                Circle()
                    .fill(Color(red: 0.02, green: 0.25, blue: 0.5))
                    .overlay(Circle().stroke(.white, lineWidth: 2 * scale))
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
        .frame(height: max(42 * scale, Theme.minTap))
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
    WoodSlider(value: $value, range: 0...1)
        .frame(width: 400)
        .padding()
        .background(.brown)
}
