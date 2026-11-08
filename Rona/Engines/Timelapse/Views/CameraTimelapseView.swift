//
//  CameraTimelapseView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import ImageIO
import SwiftUI

// Plays the camera snapshots on a loop: the child painting, sped up.
struct CameraTimelapseView: View {
    let timelapse: CameraTimelapse
    @State private var images: [CGImage] = []
    @State private var start = Date()

    var body: some View {
        TimelineView(.periodic(from: start, by: 1 / CameraTimelapse.framesPerSecond)) { context in
            let index = images.isEmpty ? 0
                : Int(context.date.timeIntervalSince(start) * CameraTimelapse.framesPerSecond) % images.count
            ZStack {
                Color.black
                if index < images.count {
                    Image(decorative: images[index], scale: 1).resizable().scaledToFit()
                } else {
                    ProgressView().tint(.white)
                }
            }
        }
        .task(id: timelapse.frames.count) {
            let frames = timelapse.frames
            images = await Task.detached(priority: .userInitiated) { frames.compactMap(Self.decode) }.value
            start = Date()
        }
    }

    nonisolated private static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}
