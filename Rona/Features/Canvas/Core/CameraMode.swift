//
//  CameraMode.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

// How the child sees the camera while painting: not at all, as a small picture in the corner, or full screen over the fabric.
nonisolated enum CameraMode: Int, CaseIterable, Equatable, Sendable {
    case off = 1
    case corner = 2
    case full = 3

    static let cameraOpacity = 0.3

    // The small picture shows only in the corner mode and only while the camera is really on.
    func showsCorner(cameraRunning: Bool) -> Bool {
        self == .corner && cameraRunning
    }

    // The full-screen picture shows only in the full mode and only while the camera is really on; otherwise the child just sees the fabric.
    func showsFull(cameraRunning: Bool) -> Bool {
        self == .full && cameraRunning
    }
}
