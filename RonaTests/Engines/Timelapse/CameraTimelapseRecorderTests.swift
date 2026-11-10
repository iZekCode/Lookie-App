//
//  CameraTimelapseRecorderTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreVideo
import Foundation
import Testing
@testable import Rona

struct CameraTimelapseRecorderTests {
    private func pixelBuffer() throws -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        CVPixelBufferCreate(kCFAllocatorDefault, 64, 48, kCVPixelFormatType_32BGRA, nil, &buffer)
        return try #require(buffer)
    }

    @Test func aRecorderMadeWithTheShippedSettingKeepsTheFirstSnapshot() throws {
        let recorder = CameraTimelapseRecorder()
        recorder.isRecording = true

        recorder.offer(try pixelBuffer(), at: 0)

        #expect(recorder.isRecording)
        #expect(recorder.snapshot() != nil)
    }

    @Test func aSwitchedOffRecorderKeepsNothingEvenWhenToldToRecord() throws {
        let recorder = CameraTimelapseRecorder(isEnabled: false)
        recorder.isRecording = true

        recorder.offer(try pixelBuffer(), at: 0)
        recorder.offer(try pixelBuffer(), at: 5)

        #expect(recorder.snapshot() == nil)
    }

    @Test func nothingIsKeptUntilRecordingStarts() throws {
        let recorder = CameraTimelapseRecorder(isEnabled: true)

        recorder.offer(try pixelBuffer(), at: 0)

        #expect(recorder.snapshot() == nil)
    }

    @Test func oneSmallPictureIsKeptEveryInterval() throws {
        let recorder = CameraTimelapseRecorder(isEnabled: true)
        recorder.isRecording = true
        let frame = try pixelBuffer()

        recorder.offer(frame, at: 0)
        recorder.offer(frame, at: 0.2)
        recorder.offer(frame, at: 0.6)

        #expect(recorder.snapshot()?.frames.count == 2)
        #expect(recorder.snapshot()?.frames.allSatisfy { $0.starts(with: [0xFF, 0xD8]) } == true)
    }

    @Test func resetForgetsTheFramesAndStoppingKeepsThem() throws {
        let recorder = CameraTimelapseRecorder(isEnabled: true)
        recorder.isRecording = true
        recorder.offer(try pixelBuffer(), at: 0)

        recorder.isRecording = false
        #expect(recorder.snapshot()?.frames.count == 1)

        recorder.reset()
        #expect(recorder.snapshot() == nil)
    }
}
