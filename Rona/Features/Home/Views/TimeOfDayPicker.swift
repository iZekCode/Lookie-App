//
//  TimeOfDayPicker.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SwiftUI

#if DEBUG
// Debug only: five small buttons on Home to force morning, day, sunset or night in the room; the clock button goes back to the real time.
struct TimeOfDayPicker: View {
    @Binding var selection: TimeOfDay?

    var body: some View {
        HStack(spacing: 8) {
            button(nil, icon: "clock", label: "Jam asli")
            button(.morning, icon: "sunrise.fill", label: "Pagi")
            button(.day, icon: "sun.max.fill", label: "Siang")
            button(.sunset, icon: "sunset.fill", label: "Sore")
            button(.night, icon: "moon.stars.fill", label: "Malam")
        }
        .padding(8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private func button(_ time: TimeOfDay?, icon: String, label: String) -> some View {
        Button { selection = time } label: {
            Image(systemName: icon)
                .scaledFont(size: 24, weight: .semibold)
                .foregroundStyle(selection == time ? Color.white : Theme.ink.opacity(0.7))
                .frame(width: Theme.minTap, height: Theme.minTap)
                .background(selection == time ? Theme.ink.opacity(0.7) : Color.clear, in: Circle())
        }
        .accessibilityLabel(label)
    }
}
#endif
