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
    // Called after a new template is saved, so the backup can send it.
    @ObservationIgnored var onSaved: @MainActor () -> Void = {}

    init(repository: any CustomTemplateRepository) {
        self.repository = repository
    }

    // Reads the child-made templates again, for example after the backup brought some from another device.
    func reload() async {
        let templates = (try? await repository.templates()) ?? []
        made = templates.compactMap(TemplateDesign.init(custom:))
    }

    // Keeps a new template and shows it first in the grid.
    func add(_ template: CustomTemplate) async throws {
        try await repository.save(template)
        if let design = TemplateDesign(custom: template) {
            made.removeAll { $0.id == design.id }
            made.insert(design, at: 0)
        }
        onSaved()
    }

    // The picture behind a template id, authored or child-made.
    func design(id: String) -> TemplateDesign? {
        TemplateCatalog.design(id: id) ?? made.first { $0.id == id }
    }
}
