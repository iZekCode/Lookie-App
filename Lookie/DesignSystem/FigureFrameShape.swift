//
//  FigureFrameShape.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import CoreGraphics

// The size of the light wooden picture frame: how wide it is for its height, and where the picture sits inside it, as shares of the frame (Figma: 451.51 by 315.62, picture at 12.72, 10.10, 426.06 by 295.43).
nonisolated enum FigureFrameShape {
    static let aspect: CGFloat = 315.62 / 451.51
    static let pictureArea = CGRect(x: 12.72 / 451.51, y: 10.10 / 315.62, width: 426.06 / 451.51, height: 295.43 / 315.62)
}
