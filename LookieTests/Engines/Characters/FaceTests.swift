//
//  FaceTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Testing
@testable import Lookie

struct FaceTests {
    private let moods: [Mood] = [.calm, .blowing, .excited, .surprised, .happy]

    @Test func everyMoodHasItsOwnFace() {
        let faces = moods.map { Face.target(for: $0) }
        for i in faces.indices {
            for j in faces.indices where i != j {
                #expect(faces[i] != faces[j])
            }
        }
    }

    @Test func mixStartsAtTheFirstFaceAndEndsAtTheSecond() {
        let a = Face.target(for: .calm), b = Face.target(for: .surprised)
        #expect(Face.mix(a, b, 0) == a)
        #expect(Face.mix(a, b, 1) == b)
    }

    @Test func mixHalfwayIsInTheMiddle() {
        let a = Face.target(for: .calm), b = Face.target(for: .surprised)
        let m = Face.mix(a, b, 0.5)
        #expect(abs(m.eyeScale - (a.eyeScale + b.eyeScale) / 2) < 1e-6)
        #expect(abs(m.mouth - (a.mouth + b.mouth) / 2) < 1e-6)
    }

    @Test func onlyTheHappyFaceHasClosedEyes() {
        #expect(Face.target(for: .happy).squint == 1)
        #expect(moods.filter { $0 != .happy }.allSatisfy { Face.target(for: $0).squint == 0 })
    }

    @Test func puffedCheeksBelongToBlowing() {
        #expect(Face.target(for: .blowing).cheeks == 1)
        #expect(Face.target(for: .calm).cheeks == 0)
    }
}
