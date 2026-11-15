//
//  SoundFadeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Testing
@testable import Lookie

struct SoundFadeTests {
    @Test func startsSilent() {
        #expect(SoundFade().isSilent)
    }

    @Test func swellsInWhileActiveAndStopsAtFull() {
        var fade = SoundFade(fadeInSeconds: 0.2)
        #expect(abs(fade.step(active: true, dt: 0.1) - 0.5) < 0.001)
        #expect(fade.step(active: true, dt: 1) == 1)
    }

    @Test func diesAwayWhenInactiveAndStopsAtSilence() {
        var fade = SoundFade(fadeInSeconds: 0.1, fadeOutSeconds: 0.4)
        fade.step(active: true, dt: 1)
        #expect(abs(fade.step(active: false, dt: 0.2) - 0.5) < 0.001)
        fade.step(active: false, dt: 1)
        #expect(fade.isSilent)
    }
}
