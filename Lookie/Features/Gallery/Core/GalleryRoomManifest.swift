//
//  GalleryRoomManifest.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import simd

// The list the designer sends with the baked gallery rooms (gallery_manifest.json): which rooms there are and which pictures each one has. The picture file for a time of day follows the pattern lightmaps/LM_<atlas>_<Time>.png.
nonisolated struct GalleryRoomManifest: Decodable, Equatable, Sendable {
    struct Model: Decodable, Equatable, Sendable {
        let file: String
        let atlases: [String: Int]?
    }

    struct Module: Decodable, Equatable, Sendable {
        let pitchM: Double
    }

    let module: Module
    let models: [String: Model]

    var modulePitchM: Double { module.pitchM }

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    // The time of day whose pictures are already inside the room files.
    static let embeddedTime = TimeOfDay.day

    // Every baked picture name, so the rooms can swap the ones that differ.
    var atlases: [String] {
        Array(Set(models.values.flatMap { $0.atlases?.keys ?? [:].keys })).sorted()
    }

    func lightmaps(for time: TimeOfDay) -> [String: String] {
        Dictionary(uniqueKeysWithValues: atlases.map { ($0, "lightmaps/LM_\($0)_\(time.rawValue).png") })
    }

    // The look for a time of day: the sky outside the window, the baked pictures and the light for the animals and frames, the same as in the home room.
    func look(for time: TimeOfDay) -> RoomLook {
        let animals = Self.animals(for: time)
        return RoomLook(backdrop: Self.backdrop(for: time), lightmaps: lightmaps(for: time),
                        light: animals.light, ambient: animals.ambient)
    }

    // Every sky node name, so the room can hide the ones that are not shown.
    static let backdrops = ["Backdrop_Day", "Backdrop_Sunset", "Backdrop_Night"]

    static func backdrop(for time: TimeOfDay) -> String {
        switch time {
        case .morning, .day: "Backdrop_Day"
        case .sunset: "Backdrop_Sunset"
        case .night: "Backdrop_Night"
        }
    }

    // How bright and what colour the frames and paintings are for a time of day: the baked wall seen on screen (measured at frame height on the iPad simulator) divided by the wall's own cream, so a white painting looks as bright as the wall next to it, and the lamp-lit night is as bright as the room.
    static func frameTint(for time: TimeOfDay) -> SIMD3<Double> {
        switch time {
        case .morning: [0.75, 0.67, 0.54]
        case .day: [0.79, 0.75, 0.67]
        case .sunset: [0.79, 0.61, 0.45]
        case .night: [0.98, 0.83, 0.62]
        }
    }

    // The designer's runtime_suggestion in lighting_presets.json: the sun is the same as the home room's, the soft light a little stronger.
    private static func animals(for time: TimeOfDay) -> (light: RoomLook.Light, ambient: RoomLook.Ambient) {
        switch time {
        case .morning:
            (RoomLook.Light(direction: [0.7199, -0.4067, -0.5624], color: [1, 0.82, 0.62], strength: 0.72),
             RoomLook.Ambient(color: [0.85, 0.78, 0.72], strength: 0.54))
        case .day:
            (RoomLook.Light(direction: [0.6197, -0.6428, -0.4503], color: [1, 0.95, 0.85], strength: 1),
             RoomLook.Ambient(color: [0.85, 0.9, 1], strength: 0.66))
        case .sunset:
            (RoomLook.Light(direction: [0.8792, -0.2079, -0.4288], color: [1, 0.52, 0.24], strength: 0.68),
             RoomLook.Ambient(color: [0.9, 0.55, 0.45], strength: 0.42))
        case .night:
            (RoomLook.Light(direction: [0.6873, -0.5592, -0.4636], color: [0.55, 0.65, 1], strength: 0.18),
             RoomLook.Ambient(color: [0.15, 0.2, 0.4], strength: 0.30))
        }
    }
}
