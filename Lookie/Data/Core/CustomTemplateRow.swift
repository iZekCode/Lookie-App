//
//  CustomTemplateRow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// A child-made template in the shape the online `custom_templates` table expects.
nonisolated struct CustomTemplateRow: Codable, Equatable, Sendable {
    let id: UUID
    let userID: UUID
    var title: String
    var paths: [String]
    var eyes: [[Double]]
    var createdAt: Date
    var deletedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case title
        case paths
        case eyes
        case createdAt = "created_at"
        case deletedAt = "deleted_at"
    }

    init(_ template: CustomTemplate, userID: UUID) {
        id = template.id
        self.userID = userID
        title = template.title
        paths = template.paths
        eyes = template.eyes
        createdAt = template.createdAt
        deletedAt = template.deletedAt
    }

    var template: CustomTemplate {
        CustomTemplate(id: id, title: title, paths: paths, eyes: eyes, createdAt: createdAt, deletedAt: deletedAt)
    }
}
