//
//  TemplatePathCleaner.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

import Foundation
import simd

// Cleans the outline paths the drawing service returns into the plain M/L/C/Z form the outline reader understands.
nonisolated enum TemplatePathCleaner {
    // Any SVG path data (relative commands, commas, H/V/Q/S/A) into absolute "M x y L x y C ... Z", or nil when nothing drawable is left.
    static func normalize(_ d: String) -> String? {
        let pattern = /[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?/
        var tokens = d.matches(of: pattern).map { String($0.output) }[...]
        var out: [String] = []
        var cur = SIMD2<Double>(0, 0)
        var start = cur
        var lastControl: SIMD2<Double>?
        var command: Character = "M"
        var points = 0

        func number() -> Double? {
            guard let t = tokens.first, let v = Double(t) else { return nil }
            tokens.removeFirst()
            return v
        }
        func pair(_ relative: Bool) -> SIMD2<Double>? {
            guard let x = number(), let y = number() else { return nil }
            return relative ? cur + SIMD2(x, y) : SIMD2(x, y)
        }
        func f(_ p: SIMD2<Double>) -> String { "\(fmt(p.x)) \(fmt(p.y))" }

        loop: while let token = tokens.first {
            if let c = token.first, c.isLetter {
                command = c
                tokens.removeFirst()
            }
            let rel = command.isLowercase
            switch Character(command.uppercased()) {
            case "M":
                guard let p = pair(rel) else { break loop }
                out.append("M \(f(p))")
                cur = p; start = p; lastControl = nil; points += 1
                command = rel ? "l" : "L"
            case "L":
                guard let p = pair(rel) else { break loop }
                out.append("L \(f(p))")
                cur = p; lastControl = nil; points += 1
            case "H":
                guard let x = number() else { break loop }
                cur = SIMD2(rel ? cur.x + x : x, cur.y)
                out.append("L \(f(cur))"); lastControl = nil; points += 1
            case "V":
                guard let y = number() else { break loop }
                cur = SIMD2(cur.x, rel ? cur.y + y : y)
                out.append("L \(f(cur))"); lastControl = nil; points += 1
            case "C":
                guard let c1 = pair(rel), let c2 = pair(rel), let p = pair(rel) else { break loop }
                out.append("C \(f(c1)) \(f(c2)) \(f(p))")
                cur = p; lastControl = c2; points += 1
            case "S":
                guard let c2 = pair(rel), let p = pair(rel) else { break loop }
                let c1 = lastControl.map { cur * 2 - $0 } ?? cur
                out.append("C \(f(c1)) \(f(c2)) \(f(p))")
                cur = p; lastControl = c2; points += 1
            case "Q", "T":
                let q: SIMD2<Double>
                if command.uppercased() == "Q" {
                    guard let given = pair(rel) else { break loop }
                    q = given
                } else {
                    q = lastControl.map { cur * 2 - $0 } ?? cur
                }
                guard let p = pair(rel) else { break loop }
                let c1 = cur + (q - cur) * (2.0 / 3.0)
                let c2 = p + (q - p) * (2.0 / 3.0)
                out.append("C \(f(c1)) \(f(c2)) \(f(p))")
                cur = p; lastControl = q; points += 1
            case "A":
                guard number() != nil, number() != nil, number() != nil, number() != nil, number() != nil,
                      let p = pair(rel) else { break loop }
                out.append("L \(f(p))")
                cur = p; lastControl = nil; points += 1
            case "Z":
                out.append("Z")
                cur = start; lastControl = nil
                if let next = tokens.first, next.first?.isLetter == false { command = rel ? "l" : "L" }
            default:
                tokens.removeFirst()
            }
        }
        guard points >= 2, out.first?.hasPrefix("M") == true else { return nil }
        return out.joined(separator: " ")
    }

    // True when the paths span a real area, so fitting them into a box will not divide by zero.
    static func isDrawable(_ paths: [String], eyes: [SIMD2<Float>]) -> Bool {
        let numbers = paths.flatMap { $0.split(separator: " ").compactMap { Float($0) } }
        var xs: [Float] = eyes.map(\.x), ys: [Float] = eyes.map(\.y)
        stride(from: 0, to: numbers.count - 1, by: 2).forEach { xs.append(numbers[$0]); ys.append(numbers[$0 + 1]) }
        guard let x0 = xs.min(), let x1 = xs.max(), let y0 = ys.min(), let y1 = ys.max() else { return false }
        return x1 - x0 > 10 && y1 - y0 > 10
    }

    // A generated picture as a template to keep, or nil when nothing drawable is left after cleaning.
    static func template(from generated: GeneratedTemplate, id: UUID = UUID(), createdAt: Date) -> CustomTemplate? {
        let paths = generated.paths.compactMap(normalize)
        let eyes = generated.eyes.filter { $0.count == 2 }
        let points = eyes.map { SIMD2(Float($0[0]), Float($0[1])) }
        guard !paths.isEmpty, isDrawable(paths, eyes: points) else { return nil }
        let title = generated.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return CustomTemplate(id: id, title: title.isEmpty ? "Gambarku" : String(title.prefix(40)), paths: paths, eyes: eyes, createdAt: createdAt)
    }

    private static func fmt(_ v: Double) -> String {
        let text = String(format: "%.1f", v)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }
}
