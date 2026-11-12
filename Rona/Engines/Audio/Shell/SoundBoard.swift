//
//  SoundBoard.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import AVFoundation
import os

// Plays the recorded sounds: the songs behind the pages, the brush while painting, the tap on a button, and the fist and open palm on the review page.
@MainActor
final class SoundBoard {
    private var music: AVAudioPlayer?
    private var track: MusicTrack?
    private let brush: AVAudioPlayer?
    private let taps: [AVAudioPlayer]
    private let fist: AVAudioPlayer?
    private let palm: AVAudioPlayer?
    private var nextTap = 0
    private var brushFade = SoundFade()
    private var palmFade = SoundFade()
    private var musicVolume: Float = 1
    private var effectsVolume: Float = 1
    private var isActive = true

    private static let musicGain: Float = 0.25
    private static let brushGain: Float = 0.9
    private static let tapGain: Float = 1
    private static let fistGain: Float = 1
    private static let palmGain: Float = 1
    private static let fistOverlap: TimeInterval = 0.3
    private static let palmLoopLength: TimeInterval = 1
    private static let songFade: TimeInterval = 0.6

    init() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif
        brush = Self.player("sound_brush", "mp3", loops: -1)
        taps = (0..<3).compactMap { _ in Self.player("sound_button", "mp3", loops: 0) }
        fist = Self.player("sound_fist", "wav", loops: 0)
        palm = Self.player("sound_palm", "wav", loops: -1)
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

    // The settings board's effects slider, 0 (silent) to 1 (normal); it covers the brush, the taps, the fist and the palm.
    func setEffectsVolume(_ level: Float) {
        effectsVolume = min(max(level, 0), 1)
        brush?.volume = Self.brushGain * effectsVolume * brushFade.level
        palm?.volume = Self.palmGain * effectsVolume * palmFade.level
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

    // A fist closing on the painting (one fist or two); a second fist closing at the same moment shares the one sound.
    func playFist() {
        guard isActive, let fist else { return }
        if fist.isPlaying, fist.currentTime < Self.fistOverlap { return }
        fist.currentTime = 0
        fist.volume = Self.fistGain * effectsVolume
        fist.play()
    }

    // Call every frame on the review page: the palm sound loops while an open hand is over the painting, and fades away after. The recording is one splash in its first second and then silence, so only that first second is looped.
    func updatePalm(touching: Bool, dt: Float) {
        guard let palm else { return }
        palmFade.step(active: touching && isActive, dt: dt)
        palm.volume = Self.palmGain * effectsVolume * palmFade.level
        if palmFade.isSilent {
            if palm.isPlaying { palm.pause() }
        } else if !palm.isPlaying {
            palm.play()
        } else if palm.currentTime >= Self.palmLoopLength {
            palm.currentTime = 0
        }
    }

    // Stops the fist and palm sounds straight away (leaving the review page).
    func silenceGestures() {
        fist?.stop()
        fist?.prepareToPlay()
        palmFade = SoundFade()
        palm?.pause()
    }

    // Call every frame while painting: the brush sound swells in while `painting` is true and fades away after.
    func updateBrush(painting: Bool, dt: Float) {
        guard let brush else { return }
        brushFade.step(active: painting && isActive, dt: dt)
        brush.volume = Self.brushGain * effectsVolume * brushFade.level
        if brushFade.isSilent {
            if brush.isPlaying { brush.pause() }
        } else if !brush.isPlaying {
            brush.play()
        }
    }

    // Stops the brush straight away (leaving the canvas).
    func silenceBrush() {
        brushFade = SoundFade()
        brush?.pause()
    }

    // The app going to the background pauses the song; coming back resumes it.
    func setActive(_ active: Bool) {
        isActive = active
        if active {
            music?.play()
        } else {
            music?.pause()
            silenceBrush()
            silenceGestures()
        }
    }

    private static func player(_ name: String, _ ext: String, loops: Int) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            Logger(subsystem: "Rona", category: "Audio").error("Missing sound file \(name).\(ext)")
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = loops
            player.prepareToPlay()
            return player
        } catch {
            Logger(subsystem: "Rona", category: "Audio").error("Cannot play \(name).\(ext): \(error.localizedDescription)")
            return nil
        }
    }
}
