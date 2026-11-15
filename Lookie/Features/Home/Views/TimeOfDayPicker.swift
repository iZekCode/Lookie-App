//
//  TimeOfDayPicker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SwiftUI

#if DEBUG
// Debug only: one small button on Home, like the performance one; a tap opens a menu to force morning, day, sunset or night in the room, or go back to the real time.
struct TimeOfDayPicker: View {
    @Binding var selection: TimeOfDay?

    var body: some View {
        Menu {
            Picker("Waktu", selection: $selection) {
                Label("Jam asli", systemImage: "clock").tag(TimeOfDay?.none)
                Label("Pagi", systemImage: "sunrise.fill").tag(TimeOfDay?.some(.morning))
                Label("Siang", systemImage: "sun.max.fill").tag(TimeOfDay?.some(.day))
                Label("Sore", systemImage: "sunset.fill").tag(TimeOfDay?.some(.sunset))
                Label("Malam", systemImage: "moon.stars.fill").tag(TimeOfDay?.some(.night))
            }
        } label: {
            Image(systemName: icon)
                .scaledFont(size: 28, weight: .semibold)
                .foregroundStyle(Theme.ink.opacity(0.35))
                .frame(width: Theme.minTap, height: Theme.minTap)
        }
        .accessibilityLabel("Waktu ruangan")
    }

    private var icon: String {
        switch selection {
        case nil: "clock"
        case .morning: "sunrise.fill"
        case .day: "sun.max.fill"
        case .sunset: "sunset.fill"
        case .night: "moon.stars.fill"
        }
    }
}
#endif
