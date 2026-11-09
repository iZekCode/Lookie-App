//
//  TapSoundButtonStyle.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import SwiftUI

extension EnvironmentValues {
    // What to do when a button is pressed; the app sets it to play the tap sound, and it does nothing by default.
    @Entry var onButtonPress: @MainActor () -> Void = {}
}

// A plain button that dims a little while pressed and makes a tap sound.
struct TapSoundButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Pressed(configuration: configuration)
    }

    private struct Pressed: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.onButtonPress) private var onPress

        var body: some View {
            configuration.label
                .opacity(configuration.isPressed ? 0.7 : 1)
                .onChange(of: configuration.isPressed) { _, pressed in
                    if pressed { onPress() }
                }
        }
    }
}

extension ButtonStyle where Self == TapSoundButtonStyle {
    static var tapSound: TapSoundButtonStyle { TapSoundButtonStyle() }
}
