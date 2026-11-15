//
//  GetReadyModeTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct GetReadyModeTests {
    @Test func followsCameraStatus() {
        #expect(GetReadyMode(.starting) == .waking)
        #expect(GetReadyMode(.running) == .checking)
        #expect(GetReadyMode(.denied) == .denied)
        #expect(GetReadyMode(.unavailable) == .unavailable)
    }

    @Test func onlyCheckingShowsThePicture() {
        #expect(GetReadyMode.checking.showsPicture)
        #expect(!GetReadyMode.waking.showsPicture)
        #expect(!GetReadyMode.denied.showsPicture)
        #expect(!GetReadyMode.unavailable.showsPicture)
    }

    @Test func onlyDeniedOffersSettings() {
        #expect(GetReadyMode.denied.offersSettings)
        #expect(!GetReadyMode.unavailable.offersSettings)
        #expect(!GetReadyMode.checking.offersSettings)
    }

    @Test func noticesAreShortAndCalm() {
        for mode in [GetReadyMode.denied, .unavailable] {
            #expect(!mode.title.isEmpty)
            #expect(!mode.message.isEmpty)
            #expect(mode.message.count < 110)
            #expect(!mode.message.contains("!!"))
        }
    }

    @Test func noticesTellTheChildTouchStillWorks() {
        #expect(GetReadyMode.denied.message.contains("jarimu"))
        #expect(GetReadyMode.unavailable.message.contains("jarimu"))
    }
}
