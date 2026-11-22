//
//  MeshResource+Ring.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit
import simd

extension MeshResource {
    // A ring (a doughnut shape) lying flat around the y axis: `radius` to the middle of its tube, `pipe` the tube's own radius. RealityKit has no ready-made one.
    static func ring(radius: Float, pipe: Float, segments: Int = 48, sides: Int = 16) throws -> MeshResource {
        var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], indices: [UInt32] = []
        for i in 0...segments {
            let a = Float(i) / Float(segments) * 2 * .pi
            let out = SIMD3(cos(a), 0, sin(a))
            for j in 0...sides {
                let b = Float(j) / Float(sides) * 2 * .pi
                let normal = out * cos(b) + SIMD3(0, sin(b), 0)
                positions.append(out * radius + normal * pipe)
                normals.append(normal)
            }
        }
        let row = UInt32(sides + 1)
        for i in 0..<UInt32(segments) {
            for j in 0..<UInt32(sides) {
                let a = i * row + j, b = (i + 1) * row + j
                indices += [a, a + 1, b, b, a + 1, b + 1]
            }
        }
        var descriptor = MeshDescriptor(name: "ring")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.primitives = .triangles(indices)
        return try MeshResource.generate(from: [descriptor])
    }
}
