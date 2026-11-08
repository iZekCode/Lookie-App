//
//  DistanceRingView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// A ring that fills while the child stands in the right place, with a picture of what to do next.
struct DistanceRingView: View {
    let hint: DistanceHint

    var body: some View {
        ZStack {
            Circle().stroke(Theme.ink.opacity(0.12), lineWidth: 12)
            Circle()
                .trim(from: 0, to: hint.progress)
                .stroke(.green, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: hint.symbol)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(hint.isInBand ? Color.green : Theme.paint)
        }
        .frame(width: 96, height: 96)
        .animation(.easeOut(duration: 0.15), value: hint.progress)
    }
}

#Preview {
    DistanceRingView(hint: DistanceHint(.holding(progress: 0.6)))
        .padding()
}
