//
//  CustomTemplateRepository.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// Where child-made templates are kept; pages use the copy on the iPad.
nonisolated protocol CustomTemplateRepository: Sendable {
    // Templates that are not deleted, newest first.
    func templates() async throws -> [CustomTemplate]
    func save(_ template: CustomTemplate) async throws
    // Marks a template as deleted instead of erasing it, so other devices hear about it.
    func delete(id: CustomTemplate.ID) async throws
}
