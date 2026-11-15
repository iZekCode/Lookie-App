//
//  HomeRoomManifest.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import simd

// The list the designer sends with the baked room (home_room_manifest.json): which pictures and sky go with each time of day.
nonisolated struct HomeRoomManifest: Decodable, Equatable, Sendable {
    let camera: String
    let atlases: [String]
    let materialForAtlas: [String: String]
    let embeddedPreset: String
    let dynamicObjects: [String]

    private let presets: [String: Preset]
    private let easelArt: EaselArt?

    // The flat plane with the house drawing in front of the easel canvas, and how bright it is at each time of day (the designer's names are MORNING, AFTERNOON, EVENING and NIGHT).
    private struct EaselArt: Decodable, Equatable, Sendable {
        let node: String
        let tintLinearMultiplier: [String: [Double]]
    }

    private struct Preset: Decodable, Equatable, Sendable {
        let backdrop: String
        let lightmaps: [String: String]
        let dynamicLight: DynamicLight
    }

    private struct DynamicLight: Decodable, Equatable, Sendable {
        let direction: [Double]
        let color: [Double]
        let strength: Double
        let ambientColor: [Double]
        let ambientStrength: Double
    }

    // The time of day whose pictures are already inside the room file.
    var embeddedTime: TimeOfDay? { TimeOfDay(rawValue: embeddedPreset) }

    // The look for a time of day; nil when the manifest leaves that time out or has a colour with fewer than three numbers.
    func look(for time: TimeOfDay) -> RoomLook? {
        guard let preset = presets[time.rawValue],
              let direction = Self.vector(preset.dynamicLight.direction),
              let color = Self.vector(preset.dynamicLight.color),
              let ambientColor = Self.vector(preset.dynamicLight.ambientColor) else { return nil }
        return RoomLook(
            backdrop: preset.backdrop,
            lightmaps: preset.lightmaps,
            light: RoomLook.Light(direction: direction, color: color, strength: preset.dynamicLight.strength),
            ambient: RoomLook.Ambient(color: ambientColor, strength: preset.dynamicLight.ambientStrength),
            pictureTint: easelTint(for: time))
    }

    // The name of the easel drawing node, without the group in front of it; nil when the manifest has no drawing.
    var easelArtNode: String? {
        easelArt.map { ($0.node as NSString).lastPathComponent }
    }

    private func easelTint(for time: TimeOfDay) -> SIMD3<Double>? {
        guard let values = easelArt?.tintLinearMultiplier[Self.easelKey(for: time)] else { return nil }
        return Self.vector(values)
    }

    private static func easelKey(for time: TimeOfDay) -> String {
        switch time {
        case .morning: "MORNING"
        case .day: "AFTERNOON"
        case .sunset: "EVENING"
        case .night: "NIGHT"
        }
    }

    // Every sky node name the manifest uses, so the room can hide the ones that are not shown.
    var backdrops: [String] {
        Array(Set(presets.values.map(\.backdrop))).sorted()
    }

    private static func vector(_ values: [Double]) -> SIMD3<Double>? {
        values.count == 3 ? SIMD3(values[0], values[1], values[2]) : nil
    }
}
