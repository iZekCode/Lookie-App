//
//  ConfettiBurst.swift
//  Lookie
//
//  Created by Rizki Laeli on 18/11/26.
//

import SwiftUI

// Paper confetti that pops up from both bottom corners with a "pew", tumbles and floats down, and pops again and again; it is drawn in one Canvas so it stays light.
struct ConfettiBurst: View {
    var still = false

    private static let colors: [Color] = [
        Color(red: 1, green: 0.42, blue: 0.62), Color(red: 1, green: 0.78, blue: 0.2), Color(red: 0.35, green: 0.8, blue: 0.55),
        Color(red: 0.4, green: 0.65, blue: 1), Color(red: 0.7, green: 0.5, blue: 1), Color(red: 1, green: 0.6, blue: 0.3)]
    private static let period: Double = 3.4
    private static let pieces: [Piece] = {
        var seed: UInt64 = 20261118
        func next() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31)
        }
        return (0..<110).map { index in
            Piece(fromLeft: index % 2 == 0, speed: 0.75 + next() * 0.7, angle: 0.18 + next() * 0.5, delay: next() * 0.35,
                  spin: (next() - 0.5) * 14, size: 0.7 + next() * 0.6, round: next() < 0.3, color: colors[index % colors.count])
        }
    }()

    private struct Piece {
        let fromLeft: Bool
        let speed: Double
        let angle: Double
        let delay: Double
        let spin: Double
        let size: Double
        let round: Bool
        let color: Color
    }

    var body: some View {
        TimelineView(.animation(paused: still)) { context in
            Canvas { graphics, size in
                let time = still ? 1.4 : context.date.timeIntervalSinceReferenceDate
                for piece in Self.pieces { draw(piece, time: time, in: &graphics, size: size) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ piece: Piece, time: Double, in graphics: inout GraphicsContext, size: CGSize) {
        let age = (time.truncatingRemainder(dividingBy: Self.period)) - piece.delay
        guard age > 0 else { return }
        let unit = size.width / 1561
        let launch = piece.speed * size.height * 1.15
        let sideways = (piece.fromLeft ? 1 : -1) * launch * (0.35 + piece.angle)
        let gravity = size.height * 1.05
        let drag = 1 - min(age / 4, 0.6)
        let x = (piece.fromLeft ? 0 : size.width) + sideways * age * 0.9 * drag + sin(age * 3 + piece.spin) * 14 * unit
        let y = size.height + 20 - launch * age + 0.5 * gravity * age * age
        let fade = min(1, (Self.period - piece.delay - age) / 0.8)
        guard y < size.height + 40, fade > 0 else { return }
        let width = 22 * unit * piece.size
        var copy = graphics
        copy.opacity = fade
        copy.translateBy(x: x, y: y)
        copy.rotate(by: .radians(age * piece.spin))
        let flip = abs(cos(age * 6 + piece.spin))
        let rect = CGRect(x: -width / 2, y: -width / 2 * flip, width: width, height: width * flip)
        copy.fill(piece.round ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: 3 * unit), with: .color(piece.color))
    }
}

// A four-point sparkle star that twinkles.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let inner = r * 0.22
        var path = Path()
        for index in 0..<8 {
            let angle = Double(index) * .pi / 4 - .pi / 2
            let radius = index % 2 == 0 ? r : inner
            let point = CGPoint(x: c.x + CGFloat(cos(angle)) * radius, y: c.y + CGFloat(sin(angle)) * radius)
            index == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
}
