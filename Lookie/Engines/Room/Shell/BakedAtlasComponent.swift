//
//  BakedAtlasComponent.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 21/11/26.
//

import RealityKit

// Marks a mesh in a baked room that shows a baked picture, so a new time of day can swap it: the picture's name and which of the mesh's materials show it.
struct BakedAtlasComponent: Component {
    var atlas: String
    var indices: [Int]
}
