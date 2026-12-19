//
//  CameraMode.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

// How the child sees the camera while painting: just the fabric, or the see-through camera picture over the whole fabric.
nonisolated enum CameraMode: String, CaseIterable, Codable, Equatable, Sendable {
    case off
    case overlay

    static let cameraOpacity = 0.3

    var toggled: CameraMode {
        self == .off ? .overlay : .off
    }

    func showsOverlay(cameraRunning: Bool) -> Bool {
        self == .overlay && cameraRunning
    }
}
