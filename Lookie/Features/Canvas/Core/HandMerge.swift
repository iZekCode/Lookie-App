//
//  HandMerge.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// Joins the camera's hands with finger or Pencil touches once per frame; each touch takes the place of the camera hand in its slot.
nonisolated enum HandMerge {
    static func merge(camera: [HandState], pointers: [HandState]) -> [HandState] {
        guard !pointers.isEmpty else { return camera }
        let taken = Set(pointers.map(\.slot))
        return camera.filter { !taken.contains($0.slot) } + pointers
    }
}
