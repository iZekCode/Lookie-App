//
//  SupabaseRepositoriesIntegrationTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Testing
@testable import Lookie

// Needs a running local Supabase (`supabase start`) and TEST_RUNNER_SUPABASE_INTEGRATION=1, otherwise skipped.
// The tests share one login on the device, so they run one after another.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["SUPABASE_INTEGRATION"] != nil))
struct SupabaseRepositoriesIntegrationTests {
    @Test func paintingAndStatsRoundTripThroughSupabase() async throws {
        let client = SupabaseConfig.makeClient()
        let userID = try await IntegrationAccount.makeUser(client)
        try await SupabaseProfileRepository(client: client)
            .record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1), for: userID)
        let gallery = SupabaseGalleryRepository(client: client)
        let statsRepository = SupabaseStatsRepository(client: client)

        let png = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="))
        let painting = Painting(templateID: "cat", paintedAt: Date(timeIntervalSince1970: 1_762_300_000))
        var stats = SessionStats()
        stats.duration = 42
        stats.pinchSeconds = [.left: 3, .right: 5]
        stats.romDegrees = [.right: 88.5]

        try await gallery.save(painting, png: png)
        try await gallery.save(painting, png: png)
        try await statsRepository.save(stats, for: painting.id)

        let listed = try await gallery.paintings()
        #expect(listed == [painting])
        #expect(try await gallery.imageData(for: painting.id) == png)
        #expect(try await statsRepository.stats(for: painting.id) == stats)
        #expect(try await statsRepository.stats(for: UUID()) == nil)

        try await gallery.delete(id: painting.id)
        #expect(try await gallery.paintings().isEmpty)
        let unknown = UUID()
        await #expect(throws: GalleryStoreError.notFound(unknown)) { try await gallery.delete(id: unknown) }
    }

    @Test func customTemplateRoundTripsThroughSupabase() async throws {
        let client = SupabaseConfig.makeClient()
        let userID = try await IntegrationAccount.makeUser(client)
        try await SupabaseProfileRepository(client: client)
            .record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1), for: userID)
        let remote = SupabaseTemplateRepository(client: client)
        var template = CustomTemplate(title: "Kucing", paths: ["M 600 300 L 700 200 L 800 300"], eyes: [[720, 450]],
                                      createdAt: Date(timeIntervalSince1970: 1_762_300_000))

        try await remote.push(template)
        try await remote.push(template)
        #expect(try await remote.allTemplates() == [template])

        template.deletedAt = Date(timeIntervalSince1970: 1_762_400_000)
        try await remote.push(template)
        #expect(try await remote.allTemplates() == [template])
    }

    @Test func nicknameRoundTripsThroughSupabase() async throws {
        let client = SupabaseConfig.makeClient()
        let userID = try await IntegrationAccount.makeUser(client)
        let profiles = SupabaseProfileRepository(client: client)
        try await profiles.record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1), for: userID)

        #expect(try await profiles.nickname(for: userID) == nil)
        try await profiles.setNickname("Bintang", for: userID)
        #expect(try await profiles.nickname(for: userID) == "Bintang")
        try await profiles.record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 2_000), version: 2), for: userID)
        #expect(try await profiles.nickname(for: userID) == "Bintang")
        try await profiles.setNickname(nil, for: userID)
        #expect(try await profiles.nickname(for: userID) == nil)
        await #expect(throws: (any Error).self) {
            try await profiles.setNickname(String(repeating: "a", count: 21), for: userID)
        }
    }
}
