//
//  CameraTimelapseView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import ImageIO
import SwiftUI

// Shows the camera snapshots in step with the painting replay: the child painting, sped up. The snapshots fill whatever room they are given and are cut at its edge, so no black bars show.
struct CameraTimelapseView: View {
    let timelapse: CameraTimelapse
    let progress: () -> Double
    @State private var images: [CGImage] = []

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1 / CameraTimelapse.framesPerSecond)) { _ in
            let index = images.isEmpty ? 0 : min(Int(progress() * Double(images.count)), images.count - 1)
            ZStack {
                Color.black
                if index < images.count {
                    Image(decorative: images[index], scale: 1).resizable().scaledToFill()
                } else {
                    ProgressView().tint(.white)
                }
            }
            .clipped()
        }
        .task(id: timelapse.frames.count) {
            let frames = timelapse.frames
            images = await Task.detached(priority: .userInitiated) { frames.compactMap(Self.decode) }.value
        }
    }

    nonisolated private static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}
