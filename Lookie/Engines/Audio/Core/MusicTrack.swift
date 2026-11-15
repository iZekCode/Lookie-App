//
//  MusicTrack.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

// The two recorded songs: one for the home page, one for every other page.
nonisolated enum MusicTrack: Sendable, CaseIterable {
    case home
    case everywhere

    var fileName: String {
        switch self {
        case .home: "bgm_home"
        case .everywhere: "bgm_all"
        }
    }

    var fileExtension: String {
        switch self {
        case .home: "mp3"
        case .everywhere: "wav"
        }
    }
}
