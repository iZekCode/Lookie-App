//
//  GuideVoice.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import AVFoundation
import os

// Plays the recorded guide clips from Resources/voice-command, one at a time, on the side of the hand they are about; the voice command slider on the settings board sets how loud.
final class GuideVoice {
    private var players: [String: AVAudioPlayer] = [:]
    private var current: AVAudioPlayer?
    private var volume: Float = 1

    var isSpeaking: Bool { current?.isPlaying ?? false }

    func setVolume(_ level: Float) {
        volume = min(max(level, 0), 1)
        current?.volume = volume
    }

    // Starts the clip; whatever was still playing is cut off.
    func play(_ cue: GuideCue) {
        stop()
        guard let player = player(for: cue.clip.fileName) else { return }
        player.pan = cue.pan
        player.volume = volume
        player.currentTime = 0
        player.play()
        current = player
    }

    func stop() {
        current?.stop()
        current = nil
    }

    private func player(for name: String) -> AVAudioPlayer? {
        if let cached = players[name] { return cached }
        let url = [nil, "voice-command"].lazy.compactMap { Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: $0) }.first
        guard let url else {
            Logger(subsystem: "Rona", category: "Audio").error("Missing guide clip \(name).mp3")
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            players[name] = player
            return player
        } catch {
            Logger(subsystem: "Rona", category: "Audio").error("Cannot play guide clip \(name): \(error.localizedDescription)")
            return nil
        }
    }
}
