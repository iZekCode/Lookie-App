//
//  DistanceHintTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct DistanceHintTests {
    @Test func everyStateHasAShortText() {
        let states: [DistanceGate.State] = [.noPerson, .tooClose, .tooFar, .offCenter, .holding(progress: 0.4), .ready]
        for state in states {
            let hint = DistanceHint(state)
            #expect(!hint.text.isEmpty)
            #expect(!hint.symbol.isEmpty)
            #expect(hint.text.count < 40)
        }
    }

    @Test func noTextAssumesTheChildIsStanding() {
        let states: [DistanceGate.State] = [.noPerson, .tooClose, .tooFar, .offCenter, .holding(progress: 0.5), .ready]
        for state in states {
            #expect(!DistanceHint(state).text.lowercased().contains("berdiri"))
        }
    }

    @Test func offCenterAsksToMoveToTheMiddle() {
        #expect(DistanceHint(.offCenter).text == "Ke tengah sedikit ya")
    }

    @Test func tooCloseAsksToStepBackAndTooFarToComeCloser() {
        #expect(DistanceHint(.tooClose).text == "Mundur sedikit")
        #expect(DistanceHint(.tooFar).text == "Maju sedikit")
    }

    @Test func ringIsEmptyOutsideTheBand() {
        for state in [DistanceGate.State.noPerson, .tooClose, .tooFar, .offCenter] {
            #expect(DistanceHint(state).progress == 0)
            #expect(!DistanceHint(state).isInBand)
        }
    }

    @Test func ringFillsWhileHoldingAndIsFullWhenReady() {
        #expect(DistanceHint(.holding(progress: 0.4)).progress == 0.4)
        #expect(DistanceHint(.holding(progress: 0.4)).isInBand)
        #expect(DistanceHint(.ready).progress == 1)
        #expect(DistanceHint(.ready).isInBand)
    }

    @Test func progressStaysInsideZeroAndOne() {
        #expect(DistanceHint(.holding(progress: 1.7)).progress == 1)
        #expect(DistanceHint(.holding(progress: -0.2)).progress == 0)
    }
}
