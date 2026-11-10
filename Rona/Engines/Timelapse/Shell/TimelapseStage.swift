//
//  TimelapseStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import SceneKit
import UIKit

// Plays the replay of one painting on a fresh easel with music, then fades to the saved picture and says it is finished.
@Observable
final class TimelapseStage {
    static let holdSeconds = 1.8

    private(set) var showsFinal = false

    @ObservationIgnored var onFinish: (() -> Void)?
    @ObservationIgnored let finalImage: UIImage?
    @ObservationIgnored let camera: CameraTimelapse?
    @ObservationIgnored let scene = SCNScene()
    @ObservationIgnored private let easel: EaselScene
    @ObservationIgnored private let replayer: PaintLayerReplayer?
    @ObservationIgnored private let conductor: TimelapseConductor
    @ObservationIgnored private let timeline: ReplayTimeline
    @ObservationIgnored private let audio: GrooveEngine?
    @ObservationIgnored private let frameDriver = FrameDriver()
    @ObservationIgnored private var held = 0.0
    @ObservationIgnored private var closed = false

    var cameraNode: SCNNode { easel.cameraNode }

    // How far the replay has come, 0 to 1; the camera film follows it.
    var progress: Double { timeline.duration > 0 ? min(conductor.replayTime / timeline.duration, 1) : 1 }

    init(recording: StrokeRecording, finalImage: UIImage?, audio: GrooveEngine?, camera: CameraTimelapse? = nil,
         cameraEnabled: Bool = CameraTimelapse.isEnabled) {
        self.finalImage = finalImage
        self.camera = cameraEnabled && camera?.isEmpty == false ? camera : nil
        self.audio = audio
        timeline = recording.timeline
        replayer = PaintLayerReplayer(recording: recording, timeline: timeline)
        easel = EaselScene(scene: scene, paint: replayer?.node ?? SCNNode())
        conductor = TimelapseConductor(timeline: timeline, notes: NoteComposer.compose(recording, timeline: timeline))
        frameDriver.onFrame = { [weak self] dt in self?.tick(dt: dt) }
    }

    func layout(size: CGSize) { easel.fit(size: size) }

    func start() {
        guard !closed else { return }
        replayer?.reset()
        showsFinal = false
        held = 0
        conductor.start(beat: audio?.beat ?? 0)
        frameDriver.start()
    }

    func stop() {
        closed = true
        frameDriver.stop()
        conductor.cancel()
    }

    // Jumps to the saved picture; with no picture to show, the strokes that are left are laid at once.
    func skip() {
        guard !showsFinal else { return }
        conductor.skip()
        if finalImage == nil { replayer?.advance(to: timeline.duration) }
        showsFinal = true
    }

    // Closes the replay now, whether it is playing or already showing the picture.
    func finish() {
        guard !closed else { return }
        stop()
        onFinish?()
    }

    func tick(dt: Double) {
        guard !closed else { return }
        let due = conductor.advance(dt: dt, beat: audio?.beat ?? 0)
        if conductor.phase != .waitingForBeat { replayer?.advance(to: conductor.replayTime) }
        for note in due { play(note) }
        if conductor.phase == .finished, !showsFinal { showsFinal = true }
        guard showsFinal else { return }
        held += dt
        if held >= Self.holdSeconds { finish() }
    }

    private func play(_ note: ReplayNote) {
        switch note.voice {
        case .note(let timbre): audio?.playNote(timbre: timbre.rawValue, pitch: note.pitch, pan: note.pan)
        case .poof: audio?.play(.poof, pan: note.pan)
        }
    }
}
