//
//  SoundBoard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import AVFoundation
import os

// Plays the recorded sounds: the songs behind the pages, the animal voices while painting (they follow the hands, see CritterVoice), the tap on a button and the "ta-daa" for a finished picture.
@MainActor
final class SoundBoard {
    private var music: AVAudioPlayer?
    private var track: MusicTrack?
    private let critters: CritterVoice?
    private let taps: [AVAudioPlayer]
    private let tadaa: AVAudioPlayer?
    private var nextTap = 0
    private var musicVolume = CanvasSettings.defaultMusicVolume
    private var effectsVolume = CanvasSettings.defaultEffectsVolume
    private var isActive = true

    private static let musicGain: Float = 0.25
    private static let tapGain: Float = 1
    private static let tadaaGain: Float = 0.35
    private static let songFade: TimeInterval = 0.6

    init() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
        critters = CritterVoice(slots: BrushVoiceDirector.slotCount)
        taps = (0..<3).compactMap { _ in Self.player("sound_button", "mp3", loops: 0) }
        tadaa = Self.player("tadaa-sound", "mp3", loops: 0)
    }

    // Starts the song for a page (nil for none) with a short cross-fade; asking for the song already playing does nothing.
    func playMusic(_ next: MusicTrack?) {
        guard next != track else { return }
        track = next
        if let old = music {
            old.setVolume(0, fadeDuration: Self.songFade)
            Task { [weak old] in
                try? await Task.sleep(for: .seconds(Self.songFade + 0.1))
                old?.stop()
            }
        }
        music = nil
        guard let next, let player = Self.player(next.fileName, next.fileExtension, loops: -1) else { return }
        player.volume = 0
        music = player
        if isActive { player.play() }
        player.setVolume(Self.musicGain * musicVolume, fadeDuration: Self.songFade)
    }

    // The settings board's music slider, 0 (silent) to 1 (normal); it covers only the songs.
    func setMusicVolume(_ level: Float) {
        musicVolume = min(max(level, 0), 1)
        music?.volume = Self.musicGain * musicVolume
    }

    // The settings board's effects slider, 0 (silent) to 1 (normal); it covers the animal voices and the taps.
    func setEffectsVolume(_ level: Float) {
        effectsVolume = min(max(level, 0), 1)
        critters?.setVolume(effectsVolume)
    }

    // Short tap sound for a pressed button.
    func tap() {
        guard isActive, !taps.isEmpty else { return }
        let player = taps[nextTap]
        nextTap = (nextTap + 1) % taps.count
        player.currentTime = 0
        player.volume = Self.tapGain * effectsVolume
        player.play()
    }

    // The happy "ta-daa" when a picture is finished.
    func celebrate() {
        guard isActive, let tadaa else { return }
        tadaa.currentTime = 0
        tadaa.volume = Self.tadaaGain * effectsVolume
        tadaa.play()
    }

    // Call every frame with the orders for the animal voices (often none).
    func updateCritters(_ commands: [CritterVoiceCommand], dt: Float) {
        critters?.apply(isActive ? commands : [], dt: dt)
    }

    // Stops the animal voices straight away (leaving the canvas).
    func silenceCritters() {
        critters?.silence()
    }

    // The app going to the background pauses the song; coming back resumes it.
    func setActive(_ active: Bool) {
        isActive = active
        if active {
            music?.play()
        } else {
            music?.pause()
            critters?.pause()
        }
    }

    private static func player(_ name: String, _ ext: String, loops: Int) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            Logger(subsystem: "Lookie", category: "Audio").error("Missing sound file \(name).\(ext)")
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = loops
            player.prepareToPlay()
            return player
        } catch {
            Logger(subsystem: "Lookie", category: "Audio").error("Cannot play \(name).\(ext): \(error.localizedDescription)")
            return nil
        }
    }
}
