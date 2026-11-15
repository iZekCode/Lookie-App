//
//  TapSoundButtonStyle.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

extension EnvironmentValues {
    // What to do when a button is pressed; the app sets it to play the tap sound, and it does nothing by default.
    @Entry var onButtonPress: @MainActor () -> Void = {}
}

// A plain button that zooms in a little while pressed or pointed at, and makes a tap sound.
struct TapSoundButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Pressed(configuration: configuration)
    }

    private struct Pressed: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.onButtonPress) private var onPress
        @State private var pointed = false

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 1.08 : pointed ? 1.04 : 1)
                .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
                .animation(.spring(response: 0.25, dampingFraction: 0.7), value: pointed)
                .onHover { pointed = $0 }
                .onChange(of: configuration.isPressed) { _, pressed in
                    if pressed { onPress() }
                }
        }
    }
}

extension ButtonStyle where Self == TapSoundButtonStyle {
    static var tapSound: TapSoundButtonStyle { TapSoundButtonStyle() }
}
