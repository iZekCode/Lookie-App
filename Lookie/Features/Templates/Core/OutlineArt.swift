//
//  OutlineArt.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import simd

// A picture to trace: SVG-style path data plus eye dots, scaled to fit a box. It is a guide only and never goes into the gallery image.
nonisolated struct OutlineArt: Equatable, Sendable {
    let paths: [String]
    let eyes: [SIMD2<Float>]
    let color: SIMD3<Float>
    var spread: Float = 1

    // Turns the outline into lines and eye dots that fit the given box (y up).
    func shape(center: SIMD2<Float>, size: SIMD2<Float>) -> (lines: [[SIMD2<Float>]], eyes: [SIMD2<Float>]) {
        let lines = paths.flatMap { Self.polylines($0) }
        let all = lines.flatMap { $0 } + eyes
        let lo = all.reduce(all[0], simd_min)
        let hi = all.reduce(all[0], simd_max)
        let scale = min(size.x / (hi.x - lo.x), size.y / (hi.y - lo.y))
        let mid = (lo + hi) * 0.5
        func place(_ p: SIMD2<Float>) -> SIMD2<Float> { center + SIMD2(p.x - mid.x, mid.y - p.y) * scale }
        return (lines.map { $0.map(place) }, eyes.map(place))
    }

    private static func polylines(_ path: String) -> [[SIMD2<Float>]] {
        let spaced = path.reduce(into: "") { s, ch in s += ch.isLetter ? " \(ch) " : String(ch) }
        var tokens = spaced.split(separator: " ").map(String.init)[...]
        func point() -> SIMD2<Float> {
            let x = Float(tokens.removeFirst()) ?? 0
            let y = Float(tokens.removeFirst()) ?? 0
            return SIMD2(x, y)
        }
        var lines: [[SIMD2<Float>]] = []
        var current: [SIMD2<Float>] = []
        var command = "M"
        while let token = tokens.first {
            if token.first?.isLetter == true {
                command = token
                tokens.removeFirst()
            }
            switch command {
            case "M":
                if current.count > 1 { lines.append(current) }
                current = [point()]
                command = "L"
            case "L":
                current.append(point())
            case "C":
                let a = current.last ?? .zero
                let c1 = point(), c2 = point(), b = point()
                for k in 1...16 {
                    let t = Float(k) / 16, u = 1 - t
                    current.append(a * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + b * (t * t * t))
                }
            case "Z":
                if let first = current.first { current.append(first) }
                if current.count > 1 { lines.append(current) }
                current = []
            default:
                tokens.removeFirst()
            }
        }
        if current.count > 1 { lines.append(current) }
        return lines
    }
}

