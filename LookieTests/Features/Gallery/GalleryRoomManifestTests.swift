//
//  GalleryRoomManifestTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct GalleryRoomManifestTests {
    private let json = """
    {"version": 2, "module": {"width_m": 7.2, "depth_m": 6.0, "pitch_m": 7.2},
     "models": {
       "Room_01": {"file": "models/Room_01.usdz", "x_offset_m": 0.0, "atlases": {"Room01": 4096, "Room01Props": 2048}},
       "Room_02": {"file": "models/Room_02.usdz", "repeat_every_m": 7.2, "atlases": {"Room02": 4096, "EndCap": 1024}},
       "painting_frame": {"file": "models/painting_frame.usdz", "aspect": "16:10"}
     }}
    """

    private func manifest() throws -> GalleryRoomManifest {
        try GalleryRoomManifest.decoder.decode(GalleryRoomManifest.self, from: Data(json.utf8))
    }

    @Test func itReadsTheRoomsAndEveryPictureName() throws {
        let manifest = try manifest()
        #expect(manifest.modulePitchM == 7.2)
        #expect(manifest.atlases == ["EndCap", "Room01", "Room01Props", "Room02"])
    }

    @Test func theModuleWidthMatchesTheLayout() throws {
        #expect(Float(try manifest().modulePitchM) == GalleryRoomLayout.pitch)
    }

    @Test func pictureFilesFollowThePattern() throws {
        let files = try manifest().lightmaps(for: .night)
        #expect(files["Room01"] == "lightmaps/LM_Room01_Night.png")
        #expect(files["EndCap"] == "lightmaps/LM_EndCap_Night.png")
        #expect(files.count == 4)
    }

    @Test func eachTimeOfDayPicksItsSky() throws {
        let manifest = try manifest()
        #expect(manifest.look(for: .morning).backdrop == "Backdrop_Day")
        #expect(manifest.look(for: .day).backdrop == "Backdrop_Day")
        #expect(manifest.look(for: .sunset).backdrop == "Backdrop_Sunset")
        #expect(manifest.look(for: .night).backdrop == "Backdrop_Night")
    }

    @Test func theNightLightIsWeakerThanTheDayLight() throws {
        let manifest = try manifest()
        #expect(manifest.look(for: .night).light.strength < manifest.look(for: .day).light.strength)
    }

    @Test func frameTintsStayInsideTheColourRange() {
        for time in TimeOfDay.allCases {
            let tint = GalleryRoomManifest.frameTint(for: time)
            #expect(tint.x > 0 && tint.x <= 1 && tint.y > 0 && tint.y <= 1 && tint.z > 0 && tint.z <= 1)
        }
    }

    @Test func theLampLitNightIsAsBrightAsTheDayForFrames() {
        let night = GalleryRoomManifest.frameTint(for: .night), day = GalleryRoomManifest.frameTint(for: .day)
        #expect(night.x + night.y + night.z >= day.x + day.y + day.z)
    }
}
