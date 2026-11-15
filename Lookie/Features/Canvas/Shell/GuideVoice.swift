//
//  GuideVoice.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 12/11/26.
//

import AVFoundation
import os

// Plays the recorded guide clips from Resources/voice-command, one after the other, on the side of the hand they are about; the voice command slider on the settings board sets how loud.
final class GuideVoice {
    private var players: [String: AVAudioPlayer] = [:]
    private var current: AVAudioPlayer?
    private var waiting: [AVAudioPlayer] = []
    private var volume: Float = 1

    // True from the first clip of a cue until the last one has finished, so the guide never talks over itself.
    var isSpeaking: Bool { (current?.isPlaying ?? false) || !waiting.isEmpty }

    func setVolume(_ level: Float) {
        volume = min(max(level, 0), 1)
        current?.volume = volume
    }

    // Starts the cue's clips one after the other; whatever was still playing is cut off.
    func play(_ cue: GuideCue) {
        stop()
        pan = cue.pan
        waiting = cue.clips.compactMap { player(for: $0.fileName) }
        playNext()
    }

    // Called every frame; moves on to the next clip of the cue when the one before has ended.
    func advance() {
        guard !waiting.isEmpty, !(current?.isPlaying ?? false) else { return }
        playNext()
    }

    func stop() {
        waiting = []
        current?.stop()
        current = nil
    }

    private var pan: Float = 0

    private func playNext() {
        guard !waiting.isEmpty else { return }
        let player = waiting.removeFirst()
        player.pan = pan
        player.volume = volume
        player.currentTime = 0
        player.play()
        current = player
    }

    private func player(for name: String) -> AVAudioPlayer? {
        if let cached = players[name] { return cached }
        let url = [nil, "voice-command"].lazy.compactMap { Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: $0) }.first
        guard let url else {
            Logger(subsystem: "Lookie", category: "Audio").error("Missing guide clip \(name).mp3")
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            players[name] = player
            return player
        } catch {
            Logger(subsystem: "Lookie", category: "Audio").error("Cannot play guide clip \(name): \(error.localizedDescription)")
            return nil
        }
    }
}
