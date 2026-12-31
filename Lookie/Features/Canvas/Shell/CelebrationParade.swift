//
//  CelebrationParade.swift
//  Lookie
//
//  Created by Rizki Laeli on 23/11/26.
//

import RealityKit
import simd

// A second set of all the characters (the two painting ones and the five sleeping ones) that flies in a see-through layer above the "you did it" message. Each one starts exactly where its twin stands, wakes up and hops up into the loop, and when the message goes it hops back to its twin before the twin takes over again.
@MainActor
final class CelebrationParade {
    struct Start {
        var tool: PaintTool
        var position: SIMD3<Float>
        var sleepiness: Float
        var size: Float
    }

    // Where a twin stands right now, so the flier lands on it.
    struct Home {
        var position: SIMD3<Float>
        var sleepiness: Float
        var size: Float
    }

    private struct Flier {
        var start: Start
        var critter: RealityCritter
    }

    let root = Entity()
    // Turns true once the layer is really on screen, so the twins hide only when the fliers can be seen.
    var isOnScreen = false
    private let camera = Entity()
    private let studio: RealityStudioLight
    private let layout: CanvasLayout
    private var fliers: [Flier] = []
    private var clock: Float = 0
    private var landingClock: Float?

    init(layout: CanvasLayout, starts: [Start]) {
        self.layout = layout
        var lens = PerspectiveCameraComponent()
        lens.fieldOfViewInDegrees = 34
        lens.near = 0.1
        lens.far = 50
        camera.components.set(lens)
        camera.position = SIMD3(0, CanvasLayout.cameraY, layout.cameraDistance)
        root.addChild(camera)
        studio = RealityStudioLight(in: root, keyFrom: SIMD3(0, 7, 6), keyStrength: RealityEasel.keyStrength, softStrength: RealityEasel.softStrength)
        for start in starts {
            let critter = start.tool.critterKind.make(color: start.tool.color, at: start.position)
            critter.sizeScale = start.size
            critter.sleepiness = start.sleepiness
            critter.appearAtOnce()
            root.addChild(critter.root)
            critter.whenHung = { [studio] model in
                studio.light(model)
                RealityCritter.saturate(model, by: RealityEasel.characterSaturation)
            }
            fliers.append(Flier(start: start, critter: critter))
        }
    }

    var tools: [PaintTool] { fliers.map(\.start.tool) }

    var hasLanded: Bool {
        guard let landingClock else { return false }
        return landingClock >= CelebrationFlight.landing + 0.35
    }

    func startLanding() {
        if landingClock == nil { landingClock = 0 }
    }

    // `homes` are the twins in the same order as the starts.
    func step(dt: Float, beatPulse: Float, homes: [Home]) {
        clock += dt
        if let landed = landingClock { landingClock = landed + dt }
        let flightSize = CanvasLayout.characterScale * 1.1
        for (index, flier) in fliers.enumerated() {
            let z = 0.9 + 0.3 * sin(clock * 1.3 + Float(index))
            let flight = CelebrationFlight.target(slot: index, count: fliers.count, clock: clock, centre: CanvasLayout.canvasCenter,
                                                  half: layout.visibleHalfSize(atZ: z), z: z)
            let target: SIMD3<Float>
            let clear = layout.visibleHalfSize(atZ: z).x * 0.6
            let sleepiness: Float
            let size: Float
            if let landed = landingClock, index < homes.count {
                let q = CelebrationFlight.progress(elapsed: landed, slot: 0, length: CelebrationFlight.landing)
                let home = homes[index]
                target = CelebrationFlight.glide(from: flight, to: home.position, progress: q, keepClear: clear)
                sleepiness = home.sleepiness * q
                size = flightSize + (home.size - flightSize) * q
            } else {
                let p = CelebrationFlight.progress(elapsed: clock, slot: index, length: CelebrationFlight.launch)
                target = CelebrationFlight.glide(from: flier.start.position, to: flight, progress: p, hop: 0.5, keepClear: clear)
                sleepiness = flier.start.sleepiness * (1 - p)
                size = flier.start.size + (flightSize - flier.start.size) * p
            }
            flier.critter.sleepiness = sleepiness
            flier.critter.sizeScale = size
            flier.critter.react(.happy, for: 0.3)
            flier.critter.update(dt: dt, target: target, visible: true, painting: false, beatPulse: beatPulse)
        }
    }

    // A flier to cheer next: its animal and where it is on the screen (-1 left, 1 right).
    func randomCheerer() -> (tool: PaintTool, pan: Float)? {
        guard let flier = fliers.randomElement() else { return nil }
        return (flier.start.tool, layout.pan(forX: flier.critter.position.value.x))
    }
}
