//
//  SupabaseTemplateGeneratorIntegrationTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

// Calls the real Gemini through a local `make-template` (run `supabase functions serve --env-file supabase/functions/.env`)
// and needs TEST_RUNNER_MAKE_TEMPLATE_INTEGRATION=1; it costs one Gemini request and about a minute, so it is off by default.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["MAKE_TEMPLATE_INTEGRATION"] != nil))
struct SupabaseTemplateGeneratorIntegrationTests {
    @Test func wordsBecomeADrawableTemplate() async throws {
        let client = SupabaseConfig.makeClient()
        let userID = try await IntegrationAccount.makeUser(client)
        try await SupabaseProfileRepository(client: client)
            .record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1), for: userID)
        let generator = SupabaseTemplateGenerator(client: client, baseURL: SupabaseConfig.url, apiKey: SupabaseConfig.key)

        let generated = try await generator.generate(photoJPEG: nil, words: "rumah kecil")
        let template = try #require(TemplatePathCleaner.template(from: generated, createdAt: Date()))
        #expect(TemplateDesign(custom: template) != nil)
    }
}
