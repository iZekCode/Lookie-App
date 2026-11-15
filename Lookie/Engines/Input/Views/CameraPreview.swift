//
//  CameraPreview.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import AVFoundation
import SwiftUI
import UIKit

// Shows the one shared camera picture; only one view holds it at a time, the newest takes it.
struct CameraPreview: UIViewRepresentable {
    let previewLayer: CameraPreviewLayer
    var fillsView = false

    final class PreviewView: UIView {
        let previewLayer: CameraPreviewLayer
        var fillsView = false

        init(previewLayer: CameraPreviewLayer) {
            self.previewLayer = previewLayer
            super.init(frame: .zero)
            layer.addSublayer(previewLayer)
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard previewLayer.superlayer === layer else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            previewLayer.frame = bounds
            previewLayer.videoGravity = fillsView ? .resizeAspectFill : .resizeAspect
            CATransaction.commit()
            if let connection = previewLayer.connection, connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = PoseTracker.mirrored
            }
            previewLayer.followDeviceRotation()
        }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView(previewLayer: previewLayer)
        view.fillsView = fillsView
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.fillsView = fillsView
        uiView.setNeedsLayout()
    }
}
