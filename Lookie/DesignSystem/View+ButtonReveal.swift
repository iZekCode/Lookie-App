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

    // Shows a group of buttons only while revealed; hidden ones take no touches and VoiceOver skips them.
    func revealed(_ shown: Bool) -> some View {
        opacity(shown ? 1 : 0)
            .allowsHitTesting(shown)
            .accessibilityHidden(!shown)
    }
}
