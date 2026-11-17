//
//  TimeOfDayPicker.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import SwiftUI

// A glass button on Home like the profile one; a tap opens a menu to pick morning, day, sunset or night in the room, or go back to the real time.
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
                .scaledFont(size: 40, weight: .semibold)
                .foregroundStyle(.black)
                .frame(width: Theme.minTap, height: Theme.minTap)
                .glassSurface(in: Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel("Waktu ruangan")
    }

    private var icon: String {
        switch selection {
        case nil: "circle.lefthalf.filled"
        case .morning: "sunrise.fill"
        case .day: "sun.max.fill"
        case .sunset: "sunset.fill"
        case .night: "moon.stars.fill"
        }
    }
}
