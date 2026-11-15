//
//  OutlineDashes.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import simd

// Cuts a line to trace into short dashes with gaps between them.
nonisolated enum OutlineDashes {
    static let dash: Float = 0.18
    static let gap: Float = 0.14

    static func cut(_ line: [SIMD2<Float>], dash: Float = OutlineDashes.dash, gap: Float = OutlineDashes.gap) -> [[SIMD2<Float>]] {
        guard let first = line.first else { return [] }
        var out: [[SIMD2<Float>]] = []
        var piece = [first]
        var drawing = true
        var left = dash
        for (start, end) in zip(line, line.dropFirst()) {
            var a = start
            var length = simd_distance(a, end)
            while length > 0 && length >= left {
                let q = a + (end - a) * (left / length)
                if drawing {
                    piece.append(q)
                    out.append(piece)
                } else {
                    piece = [q]
                }
                drawing.toggle()
                a = q
                length -= left
                left = drawing ? dash : gap
            }
            left -= length
            if drawing { piece.append(end) }
        }
        if drawing && piece.count > 1 { out.append(piece) }
        return out
    }
}
