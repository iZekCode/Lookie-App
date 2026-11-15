//
//  GetReadyMode.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Which of the four faces of the Get ready page to show, chosen from the camera status.
nonisolated enum GetReadyMode: Equatable, Sendable {
    case waking, checking, denied, unavailable

    init(_ status: CameraStatus) {
        switch status {
        case .starting: self = .waking
        case .running: self = .checking
        case .denied: self = .denied
        case .unavailable: self = .unavailable
        }
    }

    var title: String {
        switch self {
        case .waking: "Membangunkan kamera…"
        case .checking: "Bersiap!"
        case .denied: "Kamera sedang tidur"
        case .unavailable: "Kamera tidak ada"
        }
    }

    var message: String {
        switch self {
        case .waking, .checking: ""
        case .denied: "Minta orang tua menyalakan kamera di Pengaturan. Kamu tetap bisa menggambar dengan jarimu."
        case .unavailable: "Tidak apa-apa! Kamu tetap bisa menggambar dengan jarimu."
        }
    }

    var symbol: String {
        switch self {
        case .waking, .checking: "camera.fill"
        case .denied, .unavailable: "video.slash.fill"
        }
    }

    // Only a switched-off camera can be fixed from the iPad's Settings app.
    var offersSettings: Bool { self == .denied }

    var showsPicture: Bool { self == .checking }
}
