//
//  CameraTimelapseTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
@testable import Rona

struct CameraTimelapseTests {
    @Test func theCameraTimelapseIsOnOnlyWithTheConsentThatCoversIt() {
        #expect(CameraTimelapse.isEnabled)
        #expect(ConsentPolicy.currentVersion >= 2, "the camera timelapse needs consent version 2 or newer")
    }

    @Test func survivesASaveAndLoad() {
        let timelapse = CameraTimelapse(frames: [Data([1, 2, 3]), Data(), Data(repeating: 7, count: 500)])
        #expect(CameraTimelapse(data: timelapse.encoded()) == timelapse)
    }

    @Test func rejectsOtherFiles() {
        #expect(CameraTimelapse(data: Data("hello".utf8)) == nil)
        var cut = CameraTimelapse(frames: [Data(repeating: 1, count: 20)]).encoded()
        cut.removeLast(5)
        #expect(CameraTimelapse(data: cut) == nil)
    }

    @Test func aNewerFormatIsNotRead() {
        var data = CameraTimelapse(frames: [Data([1])]).encoded()
        data[4] = 9
        #expect(CameraTimelapse(data: data) == nil)
    }

    @Test func snapshotsComeEveryInterval() {
        var buffer = CameraTimelapseBuffer(interval: 0.5)
        #expect(buffer.isDue(at: 10))
        buffer.append(Data([0]), at: 10)
        #expect(!buffer.isDue(at: 10.3))
        #expect(buffer.isDue(at: 10.5))
    }

    @Test func longSittingsStayBoundedAndSpanTheWholeTime() {
        var buffer = CameraTimelapseBuffer(interval: 0.5)
        for k in 0..<2000 {
            let time = Double(k) * 0.25
            if buffer.isDue(at: time) { buffer.append(Data([UInt8(k % 256)]), at: time) }
        }
        #expect(buffer.frames.count < CameraTimelapseBuffer.maxFrames)
        #expect(buffer.interval > 0.5)
        #expect(buffer.frames.first == Data([0]))
    }

    @Test func resetForgetsEverything() {
        var buffer = CameraTimelapseBuffer(interval: 0.5)
        buffer.append(Data([1]), at: 1)
        buffer.reset()
        #expect(buffer.frames.isEmpty)
        #expect(buffer.isDue(at: 1))
    }
}
