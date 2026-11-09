//
//  MusicTrackTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Foundation
import Testing
@testable import Rona

struct MusicTrackTests {
    @Test(arguments: MusicTrack.allCases)
    func everySongIsInTheApp(track: MusicTrack) {
        #expect(Bundle.main.url(forResource: track.fileName, withExtension: track.fileExtension) != nil)
    }
}
