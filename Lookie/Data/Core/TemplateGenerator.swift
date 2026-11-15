//
//  TemplateGenerator.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// What the drawing service sends back: a title, outline paths in a 1600 by 1000 box (y down) and eye dots.
nonisolated struct GeneratedTemplate: Codable, Equatable, Sendable {
    var title: String
    var paths: [String]
    var eyes: [[Double]]
}

nonisolated enum TemplateGeneratorError: Error, Equatable {
    // This account asked for too many pictures today.
    case limitReached
    case failed(String)
}

// Turns a photo (JPEG) or a child's words into a new picture to trace; the work happens on our server.
nonisolated protocol TemplateGenerator: Sendable {
    func generate(photoJPEG: Data?, words: String?) async throws -> GeneratedTemplate
}
