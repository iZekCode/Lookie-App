//
//  SupabaseTemplateRepository.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Supabase

// Child-made templates online, one row each in `custom_templates`; only the backup uses this.
nonisolated struct SupabaseTemplateRepository: RemoteTemplates {
    let client: SupabaseClient

    func allTemplates() async throws -> [CustomTemplate] {
        let rows: [CustomTemplateRow] = try await client.from("custom_templates")
            .select()
            .order("created_at", ascending: false)
            .execute()
            .value
        return rows.map(\.template)
    }

    func push(_ template: CustomTemplate) async throws {
        let row = CustomTemplateRow(template, userID: try await client.auth.session.user.id)
        try await client.from("custom_templates")
            .upsert(row, onConflict: "id", returning: .minimal)
            .execute()
    }
}
