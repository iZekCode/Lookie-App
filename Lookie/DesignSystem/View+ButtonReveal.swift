//
//  View+ButtonReveal.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

extension View {
    // Hides the page's buttons by themselves once their few seconds are up, and fades them in and out.
    func hidesButtonsInTime(_ reveal: Binding<ButtonReveal>) -> some View {
        animation(.easeInOut(duration: 0.25), value: reveal.wrappedValue.hidesAt == nil)
            .task(id: reveal.wrappedValue.hidesAt) {
                guard let hidesAt = reveal.wrappedValue.hidesAt else { return }
                try? await Task.sleep(for: .seconds(max(hidesAt.timeIntervalSinceNow, 0)))
                guard !Task.isCancelled, !reveal.wrappedValue.isShown(at: Date()) else { return }
                reveal.wrappedValue.hide()
            }
    }

    // Shows a group of buttons only while revealed; hidden ones take no touches and VoiceOver skips them. With VoiceOver or Switch Control on, the buttons always stay.
    func revealed(_ shown: Bool) -> some View {
        modifier(Revealed(shown: shown))
    }
}

// Keeps the buttons on screen for anyone using an assistive technology, who cannot tap the page to bring them back.
private struct Revealed: ViewModifier {
    let shown: Bool
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl

    func body(content: Content) -> some View {
        let visible = shown || voiceOver || switchControl
        content
            .opacity(visible ? 1 : 0)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
    }
}
