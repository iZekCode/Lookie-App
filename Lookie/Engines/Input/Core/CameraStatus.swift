//
//  CameraStatus.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// How the front camera is doing; "starting" also covers a camera that has not been asked yet.
nonisolated enum CameraStatus: Equatable, Sendable {
    case starting, running, denied, unavailable

    var isRunning: Bool { self == .running }

    var isBlocked: Bool { self == .denied || self == .unavailable }
}
