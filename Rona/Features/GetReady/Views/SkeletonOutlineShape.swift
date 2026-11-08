//
//  SkeletonOutlineShape.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The head and shoulders outline as a SwiftUI shape.
struct SkeletonOutlineShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path(SkeletonOutline.path(in: rect))
    }
}
