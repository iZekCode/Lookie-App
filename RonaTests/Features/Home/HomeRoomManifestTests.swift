//
//  HomeRoomManifestTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import Testing
@testable import Rona

struct HomeRoomManifestTests {
    private func json(nightDirection: String = "[0.5, -0.5, -0.5]") -> Data {
        Data("""
        {
          "camera": "App_Camera",
          "atlases": ["Room"],
          "materialForAtlas": { "Room": "LM_Room" },
          "embeddedPreset": "Day",
          "dynamicObjects": ["Bird"],
          "presets": {
            "Day": {
              "backdrop": "Backdrop_Day",
              "lightmaps": { "Room": "lightmaps/LM_Room_Day.png" },
              "dynamicLight": { "direction": [0.6, -0.6, -0.4], "color": [1, 0.95, 0.85], "strength": 1,
                                "ambientColor": [0.85, 0.9, 1], "ambientStrength": 0.55 }
            },
            "Night": {
              "backdrop": "Backdrop_Night",
              "lightmaps": { "Room": "lightmaps/LM_Room_Night.png" },
              "dynamicLight": { "direction": \(nightDirection), "color": [0.55, 0.65, 1], "strength": 0.18,
                                "ambientColor": [0.15, 0.2, 0.4], "ambientStrength": 0.25 }
            }
          }
        }
        """.utf8)
    }

    private func manifest(_ data: Data) throws -> HomeRoomManifest {
        try JSONDecoder().decode(HomeRoomManifest.self, from: data)
    }

    @Test func readsTheNamesTheRoomFileNeeds() throws {
        let m = try manifest(json())
        #expect(m.camera == "App_Camera")
        #expect(m.atlases == ["Room"])
        #expect(m.materialForAtlas == ["Room": "LM_Room"])
        #expect(m.embeddedTime == .day)
    }

    @Test func lookHoldsTheBackdropPicturesAndLights() throws {
        let look = try #require(try manifest(json()).look(for: .night))
        #expect(look.backdrop == "Backdrop_Night")
        #expect(look.lightmaps == ["Room": "lightmaps/LM_Room_Night.png"])
        #expect(look.light.direction == [0.5, -0.5, -0.5])
        #expect(look.light.strength == 0.18)
        #expect(look.ambient.color == [0.15, 0.2, 0.4])
        #expect(look.ambient.strength == 0.25)
    }

    @Test func aTimeLeftOutOfTheManifestHasNoLook() throws {
        #expect(try manifest(json()).look(for: .morning) == nil)
    }

    @Test func aDirectionWithTwoNumbersHasNoLook() throws {
        #expect(try manifest(json(nightDirection: "[0.5, -0.5]")).look(for: .night) == nil)
    }

    @Test func backdropsAreListedOnceEach() throws {
        #expect(try manifest(json()).backdrops == ["Backdrop_Day", "Backdrop_Night"])
    }

    @Test func theShippedManifestCoversEveryTimeOfDay() throws {
        let url = try #require(Bundle(for: BundleToken.self).url(forResource: "home_room_manifest", withExtension: "json", subdirectory: "home-room")
                               ?? Bundle.main.url(forResource: "home_room_manifest", withExtension: "json", subdirectory: "home-room")
                               ?? Bundle.main.url(forResource: "home_room_manifest", withExtension: "json"))
        let m = try manifest(Data(contentsOf: url))
        for time in TimeOfDay.allCases {
            let look = try #require(m.look(for: time))
            #expect(Set(look.lightmaps.keys) == Set(m.atlases))
        }
    }
}

private final class BundleToken {}
