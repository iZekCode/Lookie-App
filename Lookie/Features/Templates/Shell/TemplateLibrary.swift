//
//  TemplateLibrary.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Observation

// Every picture a child can trace: the authored ones plus the ones they made, read from the iPad.
@MainActor
@Observable
final class TemplateLibrary {
    private(set) var made: [TemplateDesign] = []

    @ObservationIgnored private let repository: any CustomTemplateRepository
    @ObservationIgnored var onSaved: @MainActor () -> Void = {}

    init(repository: any CustomTemplateRepository) {
        self.repository = repository
    }

    func reload() async {
        let templates = (try? await repository.templates()) ?? []
        made = templates.compactMap(TemplateDesign.init(custom:))
    }

    func add(_ template: CustomTemplate) async throws {
        try await repository.save(template)
        if let design = TemplateDesign(custom: template) {
            made.removeAll { $0.id == design.id }
            made.insert(design, at: 0)
        }
        onSaved()
    }

    func remove(id: String) async {
        guard let uuid = CustomTemplate.id(fromTemplateID: id) else { return }
        try? await repository.delete(id: uuid)
        made.removeAll { $0.id == id }
        onSaved()
    }

    func design(id: String) -> TemplateDesign? {
        TemplateCatalog.design(id: id) ?? made.first { $0.id == id }
    }
}
