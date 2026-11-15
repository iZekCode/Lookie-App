//
//  CameraNote.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// The short note shown on the canvas when the camera is off or missing; there is none while the camera works or is waking up.
nonisolated struct CameraNote: Equatable, Sendable {
    let symbol: String
    let text: String

    init?(status: CameraStatus) {
        switch status {
        case .starting, .running:
            return nil
        case .denied:
            symbol = "video.slash.fill"
            text = "Kamera mati. Menggambar dengan jari saja ya!"
        case .unavailable:
            symbol = "video.slash.fill"
            text = "Kamera tidak ada. Menggambar dengan jari saja ya!"
        }
    }
}
