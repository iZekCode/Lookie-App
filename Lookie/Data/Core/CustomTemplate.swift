//
//  CustomTemplate.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// A picture to trace that a child made with "Buat Sendiri"; a deleted one keeps a deleted date so the delete can be backed up.
nonisolated struct CustomTemplate: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    var title: String
    var paths: [String]
    var eyes: [[Double]]
    var createdAt: Date
    var deletedAt: Date?

    var isDeleted: Bool { deletedAt != nil }

    static let templateIDPrefix = "custom-"

    // The id a painting saves, so it can show this outline again.
    var templateID: String { Self.templateIDPrefix + id.uuidString.lowercased() }

    // The template behind a painting's template id, when it is one a child made.
    static func id(fromTemplateID templateID: String) -> UUID? {
        guard templateID.hasPrefix(templateIDPrefix) else { return nil }
        return UUID(uuidString: String(templateID.dropFirst(templateIDPrefix.count)))
    }

    init(id: UUID = UUID(), title: String, paths: [String], eyes: [[Double]] = [], createdAt: Date, deletedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.paths = paths
        self.eyes = eyes
        self.createdAt = createdAt
        self.deletedAt = deletedAt
    }
}
