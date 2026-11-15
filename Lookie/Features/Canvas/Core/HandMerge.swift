//
//  HandMerge.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// Joins the camera's hands with a finger or Pencil touch once per frame; the touch takes the left hand's place.
nonisolated enum HandMerge {
    static func merge(camera: [HandState], pointer: HandState?) -> [HandState] {
        guard let pointer else { return camera }
        return camera.filter { $0.slot != pointer.slot } + [pointer]
    }
}
