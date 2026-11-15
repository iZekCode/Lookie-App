//
//  Spring1.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// A bouncy single number: it chases its target, overshoots a little and settles.
nonisolated struct Spring1: Sendable {
    var value: Float
    var velocity: Float = 0

    init(_ value: Float) { self.value = value }

    mutating func step(to target: Float, stiffness: Float, damping: Float, dt: Float) {
        var remaining = dt
        while remaining > 0 {
            let h = min(remaining, 1.0 / 120.0)
            let a = (target - value) * stiffness - velocity * damping
            velocity += a * h
            value += velocity * h
            remaining -= h
        }
    }
}
