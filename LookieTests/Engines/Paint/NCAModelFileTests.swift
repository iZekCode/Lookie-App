//
//  NCAModelFileTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Testing
import simd
@testable import Lookie

// Checks that Resources/nca.bin has the exact shape PaintLayer reads, and that the numbers PaintLayer and the Metal shader use agree with it.
struct NCAModelFileTests {
    // These come from the training run (tools/nca) and the shader constants kNCAChannels and kNCAHidden.
    private let channels = 12
    private let hidden = 96
    private var inputs: Int { channels * 4 }
    private var weightsPerModel: Int { hidden * inputs + hidden + channels * hidden }
    private var modelCount: Int { Paint.colors.count }
    private var meanFloats: Int { 4 }

    private func floats() throws -> [Float] {
        let url = try #require(Bundle.main.url(forResource: "nca", withExtension: "bin"))
        let data = try Data(contentsOf: url)
        return data.withUnsafeBytes { raw in
            (0..<data.count / 4).map { Float(bitPattern: UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self))) }
        }
    }

    private func weights(of model: Int, in all: [Float]) -> ArraySlice<Float> {
        all[model * weightsPerModel..<(model + 1) * weightsPerModel]
    }

    private func mean(of model: Int, in all: [Float]) -> [Float] {
        let start = modelCount * weightsPerModel + model * meanFloats
        return Array(all[start..<start + meanFloats])
    }

    private static let shaderPath = "Lookie/Engines/Paint/Shell/PaintShaders.metal"
    private static let paintLayerPath = "Lookie/Engines/Paint/Shell/PaintLayer.swift"

    private static func sourceURL(_ path: String) -> URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { url.deleteLastPathComponent() }
        return url.appendingPathComponent(path)
    }

    // On Xcode Cloud the tests run without the source files, so the source check is skipped there.
    private static var sourcesAreOnDisk: Bool {
        [shaderPath, paintLayerPath].allSatisfy { FileManager.default.fileExists(atPath: sourceURL($0).path) }
    }

    @Test func oneModelIs5856Weights() {
        #expect(weightsPerModel == 5856)
    }

    @Test func fileSizeIsSixModelsAndSixMeans() throws {
        let url = try #require(Bundle.main.url(forResource: "nca", withExtension: "bin"))
        let size = try Data(contentsOf: url).count
        #expect(modelCount == 6)
        #expect(size == (modelCount * weightsPerModel + modelCount * meanFloats) * MemoryLayout<Float>.stride)
        #expect(size == 140_640)
    }

    @Test func everyNumberIsFinite() throws {
        #expect(try floats().allSatisfy { $0.isFinite })
    }

    @Test func eachModelHasTrainedWeightsOfSaneSize() throws {
        let all = try floats()
        for m in 0..<modelCount {
            let w = weights(of: m, in: all)
            let w1 = w.prefix(hidden * inputs)
            let w2 = w.suffix(channels * hidden)
            #expect(w1.contains { $0 != 0 }, "model \(m): w1 is empty")
            #expect(w2.contains { $0 != 0 }, "model \(m): w2 is still zero, so it never learned")
            #expect(w.allSatisfy { abs($0) < 2 }, "model \(m): a weight is bigger than 2")
        }
    }

    @Test func modelsAreAllDifferent() throws {
        let all = try floats()
        for a in 0..<modelCount {
            for b in (a + 1)..<modelCount {
                #expect(weights(of: a, in: all) != weights(of: b, in: all), "models \(a) and \(b) are the same")
            }
        }
    }

    @Test func meansAreColoursThatMatchTheirPaintSlot() throws {
        let all = try floats()
        for m in 0..<modelCount {
            let rgba = mean(of: m, in: all)
            #expect(rgba[3] == 0, "model \(m): the fourth mean value is padding and stays 0")
            #expect(rgba[0...2].allSatisfy { (0...1).contains($0) })
            let paint = Paint.colors[m]
            let strongestMean = rgba[0...2].enumerated().max { $0.element < $1.element }?.offset
            let strongestPaint = [paint.x, paint.y, paint.z].enumerated().max { $0.element < $1.element }?.offset
            #expect(strongestMean == strongestPaint, "model \(m) does not look like paint colour \(m)")
        }
    }

    @Test func everyCharacterColourHasAModel() {
        for tool in PaintTool.allCases {
            #expect(tool.colorIndex < modelCount)
        }
    }

    // The numbers inside the shader and PaintLayer cannot be read from a test, so the test reads their source text. Local runs only.
    @Test(.enabled(if: NCAModelFileTests.sourcesAreOnDisk))
    func shaderAndPaintLayerAgreeWithTheFile() throws {
        let shader = try String(contentsOf: Self.sourceURL(Self.shaderPath), encoding: .utf8)
        #expect(shader.contains("constant int kNCAChannels = \(channels);"))
        #expect(shader.contains("constant int kNCAHidden = \(hidden);"))
        let layer = try String(contentsOf: Self.sourceURL(Self.paintLayerPath), encoding: .utf8)
        #expect(layer.contains("ncaModelCount = \(modelCount)"))
        #expect(layer.contains("ncaWeightCount = \(weightsPerModel)"))
        #expect(layer.contains("ncaStride: Float = 1"))
        #expect(layer.contains("ncaJitter: Float = 0"))
        #expect(layer.contains("ncaDT: Float = 1"))
        #expect(layer.contains("ncaFireRate: Float = 0.5"))
    }
}
