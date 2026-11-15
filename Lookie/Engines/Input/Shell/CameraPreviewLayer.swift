//
//  CameraPreviewLayer.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import AVFoundation

// The one live camera picture that every page shares.
nonisolated final class CameraPreviewLayer: AVCaptureVideoPreviewLayer {
    private var rotation: AVCaptureDevice.RotationCoordinator?
    private var rotationObserver: NSKeyValueObservation?

    // Keeps the camera picture upright when the iPad is turned around; safe to call often.
    func followDeviceRotation() {
        if let rotation {
            _ = apply(rotation.videoRotationAngleForHorizonLevelPreview)
            return
        }
        guard connection != nil,
              let device = (session?.inputs.first as? AVCaptureDeviceInput)?.device else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: self)
        guard apply(coordinator.videoRotationAngleForHorizonLevelPreview) else { return }
        rotation = coordinator
        rotationObserver = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview) { [weak self] coordinator, _ in
            let angle = coordinator.videoRotationAngleForHorizonLevelPreview
            DispatchQueue.main.async { _ = self?.apply(angle) }
        }
    }

    @discardableResult
    private func apply(_ angle: CGFloat) -> Bool {
        guard let connection, connection.isVideoRotationAngleSupported(angle) else { return false }
        connection.videoRotationAngle = angle
        return true
    }
}
