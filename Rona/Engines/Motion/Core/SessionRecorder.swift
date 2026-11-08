//
//  SessionRecorder.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// Collects one painting's movement numbers: time and heatmap per hand, grip cycles, and arm reach from the body pose. Fed every frame, read once at the end.
nonisolated struct SessionRecorder: Sendable {
    // One camera hand this frame; touch never gets here.
    struct Hand: Sendable {
        var slot: Int
        var pose: HandPose
        var painting: Bool
        var canvas: SIMD2<Float>?
    }

    static let minimumConfidence: Float = 0.5

    private let mirrored: Bool
    private var duration: Double = 0
    private var sawCameraHands = false
    private var sawBody = false
    private var painting: [Side: Double] = [:]
    private var heat = [Double](repeating: 0, count: SessionStats.heatmapColumns * SessionStats.heatmapRows)
    private var sideHeat: [Side: [Double]] = [:]
    private var lastPose: [Side: HandPose] = [:]
    private var gripCycles: [Side: Int] = [:]

    private var abduction = PeakTracker()
    private var elbow = PeakTracker()
    private var height = PeakTracker()
    private var lean = PeakTracker()
    private var wristX = PeakTracker()
    private var wristY = PeakTracker()
    private var reachPoints: [Side: [SIMD2<Double>]] = [:]

    // `mirrored` is true when the camera picture is shown flipped like a mirror, so the screen's right is the child's right.
    init(mirrored: Bool) {
        self.mirrored = mirrored
    }

    private func side(ofScreenSlot slot: Int) -> Side {
        (slot == 0) == mirrored ? .left : .right
    }

    // MARK: Hands

    mutating func record(hands: [Hand], dt: Double) {
        duration += dt
        if !hands.isEmpty { sawCameraHands = true }
        for hand in hands {
            let side = side(ofScreenSlot: hand.slot)
            let closed = hand.pose == .fist
            if let before = lastPose[side], before == .fist, !closed {
                gripCycles[side, default: 0] += 1
            }
            lastPose[side] = closed ? .fist : .open

            guard hand.painting, let p = hand.canvas else { continue }
            painting[side, default: 0] += dt
            let columns = SessionStats.heatmapColumns, rows = SessionStats.heatmapRows
            let column = min(max(Int(p.x * Float(columns)), 0), columns - 1)
            let row = min(max(Int(p.y * Float(rows)), 0), rows - 1)
            heat[row * columns + column] += dt
            sideHeat[side, default: [Double](repeating: 0, count: columns * rows)][row * columns + column] += dt
        }
    }

    // MARK: Body

    mutating func record(body: BodyFrame, at time: Double) {
        let aspect = body.imageAspect
        func point(_ joint: BodyJoint) -> SIMD2<Double>? {
            guard let p = body[joint], p.confidence >= Self.minimumConfidence else { return nil }
            return SIMD2(Double(p.location.x * aspect), Double(p.location.y))
        }
        guard let shoulderA = point(.leftShoulder), let shoulderB = point(.rightShoulder) else { return }
        let width = simd_distance(shoulderA, shoulderB)
        guard width > 1e-3 else { return }
        sawBody = true

        let line = shoulderB - shoulderA
        lean.add(Self.degrees(atan2(abs(line.y), abs(line.x))), at: time, key: .left)

        // Vision's labels flip on a mirrored picture, so each arm is named by where its shoulder sits.
        let chains: [(shoulder: SIMD2<Double>, other: SIMD2<Double>, elbow: BodyJoint, wrist: BodyJoint, hip: BodyJoint)] = [
            (shoulderA, shoulderB, .leftElbow, .leftWrist, .leftHip),
            (shoulderB, shoulderA, .rightElbow, .rightWrist, .rightHip),
        ]
        for chain in chains {
            let onImageRight = chain.shoulder.x > chain.other.x
            let side: Side = onImageRight == mirrored ? .right : .left
            let shoulder = chain.shoulder
            guard let elbowPoint = point(chain.elbow) else { continue }

            let trunk: SIMD2<Double>
            if let hip = point(chain.hip) {
                trunk = hip - shoulder
            } else {
                let across = chain.other - shoulder
                let perpendicular = SIMD2(-across.y, across.x)
                trunk = perpendicular.y >= 0 ? perpendicular : -perpendicular
            }
            abduction.add(Self.angle(elbowPoint - shoulder, trunk), at: time, key: side)

            guard let wrist = point(chain.wrist) else { continue }
            elbow.add(Self.angle(shoulder - elbowPoint, wrist - elbowPoint), at: time, key: side)
            height.add((shoulder.y - wrist.y) / width, at: time, key: side)
            // The wrist is measured against its own shoulder in shoulder widths, so walking around is not reach.
            let reach = (wrist - shoulder) / width
            if let x = wristX.add(reach.x, at: time, key: side), let y = wristY.add(reach.y, at: time, key: side) {
                let p = SIMD2(x, y)
                if let last = reachPoints[side]?.last, simd_distance(last, p) < 0.05 { continue }
                reachPoints[side, default: []].append(p)
            }
        }
    }

    // MARK: Result

    // Nil when no camera hand or body was ever seen, because touch painting records nothing.
    func finish() -> SessionStats? {
        guard sawCameraHands || sawBody else { return nil }
        var stats = SessionStats()
        stats.duration = duration
        stats.pinchSeconds = painting
        stats.heatmap = Self.hundredths(heat)
        stats.sideHeatmaps = sideHeat.mapValues(Self.hundredths)
        stats.gripCycles = gripCycles
        stats.romDegrees = abduction.peaks
        stats.elbowExtension = elbow.peaks
        stats.reachHeight = height.peaks
        stats.reachArea = reachPoints.compactMapValues { $0.count >= 3 ? ConvexHull.area(of: $0) : nil }
        stats.maxTrunkLean = lean.peaks[.left] ?? 0
        return stats
    }

    private static func hundredths(_ seconds: [Double]) -> [UInt16] {
        seconds.map { UInt16(min(($0 * 100).rounded(), Double(UInt16.max))) }
    }

    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }

    private static func angle(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        let la = simd_length(a), lb = simd_length(b)
        guard la > 1e-9, lb > 1e-9 else { return 0 }
        return degrees(acos(min(max(simd_dot(a, b) / (la * lb), -1), 1)))
    }
}
