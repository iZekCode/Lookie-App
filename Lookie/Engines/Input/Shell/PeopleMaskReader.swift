//
//  PeopleMaskReader.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

import CoreVideo
import Vision
import os

// Finds where each person is in a camera picture, on its own queue so the hands never wait; it skips pictures while it is busy.
nonisolated final class PeopleMaskReader: @unchecked Sendable {
    static let gridWidth = 96

    private let queue = DispatchQueue(label: "lookie.camera.people", qos: .userInitiated)
    private let request = VNGeneratePersonInstanceMaskRequest()
    private let state = OSAllocatedUnfairLock(initialState: (latest: (PeopleMask, version: Int)?.none, busy: false, version: 0))

    var latest: (PeopleMask, version: Int)? { state.withLock { $0.latest } }

    func read(_ pixelBuffer: CVPixelBuffer) {
        let start = state.withLock { state -> Bool in
            guard !state.busy else { return false }
            state.busy = true
            return true
        }
        guard start else { return }
        queue.async { [self] in
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
            var mask: PeopleMask?
            if (try? handler.perform([request])) != nil {
                mask = request.results?.first.map(Self.mask(from:)) ?? Self.empty
            }
            state.withLock { state in
                state.busy = false
                if let mask {
                    state.version += 1
                    state.latest = (mask, state.version)
                }
            }
        }
    }

    func clear() { state.withLock { $0.latest = nil } }

    private static let empty = PeopleMask(width: gridWidth, height: gridWidth * 9 / 16,
                                          labels: [UInt8](repeating: 0, count: gridWidth * (gridWidth * 9 / 16)))

    // Shrinks Vision's mask to a small grid, keeping which person covers each cell.
    private static func mask(from observation: VNInstanceMaskObservation) -> PeopleMask {
        let buffer = observation.instanceMask
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        guard let base = CVPixelBufferGetBaseAddress(buffer), width > 0, height > 0 else { return empty }
        let bytes = base.assumingMemoryBound(to: UInt8.self)
        let gridHeight = max(1, gridWidth * height / width)
        var labels = [UInt8](repeating: 0, count: gridWidth * gridHeight)
        for gy in 0..<gridHeight {
            let y = min(height - 1, (2 * gy + 1) * height / (2 * gridHeight))
            for gx in 0..<gridWidth {
                let x = min(width - 1, (2 * gx + 1) * width / (2 * gridWidth))
                labels[gy * gridWidth + gx] = bytes[y * rowBytes + x]
            }
        }
        return PeopleMask(width: gridWidth, height: gridHeight, labels: labels)
    }
}
