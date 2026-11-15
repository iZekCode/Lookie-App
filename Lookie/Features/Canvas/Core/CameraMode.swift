//
//  CameraMode.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

// How the child sees the camera while painting: just the fabric, or the see-through camera picture over the whole fabric.
nonisolated enum CameraMode: CaseIterable, Equatable, Sendable {
    case off
    case overlay

    static let cameraOpacity = 0.3

    // The camera button on the canvas flips between the two.
    var toggled: CameraMode {
        self == .off ? .overlay : .off
    }

    // The camera picture shows only in the overlay mode and only while the camera is really on; otherwise the child just sees the fabric.
    func showsOverlay(cameraRunning: Bool) -> Bool {
        self == .overlay && cameraRunning
    }
}
