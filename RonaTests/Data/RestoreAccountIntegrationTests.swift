//
//  RestoreAccountIntegrationTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation
import Supabase
import Testing
@testable import Rona

// A guest iPad moves to an existing account on a real local Supabase; needs `supabase start` and TEST_RUNNER_SUPABASE_INTEGRATION=1.
// The Apple step itself cannot run locally (it needs a real Apple token), so the test swaps the session with the saved one.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["SUPABASE_INTEGRATION"] != nil))
struct RestoreAccountIntegrationTests {
    private struct StoredConsent: Decodable {
        let consentVersion: Int

        enum CodingKeys: String, CodingKey { case consentVersion = "consent_version" }
    }

    private struct Device {
        let store: LocalGalleryStore
        let engine: SyncEngine
        let folder: URL
    }

    private func makeDevice(service: SupabaseAuthService, remote: SupabaseRemoteGallery) async -> Device {
        let folder = FileManager.default.temporaryDirectory.appending(path: "rona-restore-\(UUID().uuidString)", directoryHint: .isDirectory)
        let store = LocalGalleryStore(folder: folder)
        let uploader = BackgroundImageUploader(baseURL: SupabaseConfig.url, apiKey: SupabaseConfig.key,
                                               identifier: "test.\(UUID().uuidString)") { try await service.uploadCredentials() }
        let engine = SyncEngine(local: store, remote: remote, uploader: uploader,
                                backoff: Backoff(first: 1, ceiling: 2), maxAttempts: 3)
        uploader.setOnFinish { id, success in Task { await engine.imageUploadFinished(id, success: success) } }
        await engine.enable()
        return Device(store: store, engine: engine, folder: folder)
    }

    private func syncUntil(_ device: Device, _ what: String, _ condition: () async throws -> Bool) async throws {
        for _ in 0..<30 {
            await device.engine.run()
            if try await condition() { return }
            try await Task.sleep(for: .seconds(1))
        }
        Issue.record("timed out waiting for: \(what)")
    }

    private func userID(_ state: AuthState) -> UUID? {
        if case .signedIn(let id, _) = state { return id }
        return nil
    }

    @Test func aGuestIPadGetsTheExistingAccountsPaintingsAndKeepsItsOwn() async throws {
        let client = SupabaseConfig.makeClient()
        let service = SupabaseAuthService(client: client)
        let profiles = SupabaseProfileRepository(client: client)
        let remote = SupabaseRemoteGallery(gallery: SupabaseGalleryRepository(client: client),
                                           stats: SupabaseStatsRepository(client: client))
        let png = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="))

        // The existing account, with a newer agreement and one painting with stats.
        let existingID = try #require(userID(try await service.signInAnonymously()))
        try await profiles.record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 2_000), version: 2), for: existingID)
        let old = await makeDevice(service: service, remote: remote)
        defer { try? FileManager.default.removeItem(at: old.folder) }
        let theirs = Painting(templateID: "cat", paintedAt: Date(timeIntervalSince1970: 1_762_300_000))
        var stats = SessionStats()
        stats.duration = 42
        try await old.store.save(theirs, png: png)
        try await old.store.save(stats, for: theirs.id)
        try await syncUntil(old, "the existing account's painting on the server") {
            try await old.store.syncSnapshot().first?.sync == SyncState(imageUploaded: true, imageInFlight: false, statsPushed: true)
        }
        let saved = try await client.auth.session

        // A new iPad: a guest with one painting of its own, already backed up to the guest.
        let guestID = try #require(userID(try await service.signInAnonymously()))
        #expect(guestID != existingID)
        try await profiles.record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1), for: guestID)
        let device = await makeDevice(service: service, remote: remote)
        defer { try? FileManager.default.removeItem(at: device.folder) }
        let mine = Painting(templateID: "fish", paintedAt: Date(timeIntervalSince1970: 1_762_400_000))
        try await device.store.save(mine, png: png)
        try await syncUntil(device, "the guest's painting on the server") {
            try await device.store.syncSnapshot().first?.sync.imageUploaded == true
        }

        // The switch, as AuthStage does it: pause, change the user, forget the backup state, resume.
        await device.engine.disable()
        try await client.auth.setSession(accessToken: saved.accessToken, refreshToken: saved.refreshToken)
        try await device.store.resetSyncState()
        try await profiles.record(ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1), for: existingID)
        await device.engine.enable()

        try await syncUntil(device, "both paintings on the device and on the existing account") {
            let local = try await device.store.syncSnapshot()
            let online = Set(try await remote.allPaintings().map(\.id))
            return local.count == 2 && local.allSatisfy { $0.sync.imageUploaded } && online == [theirs.id, mine.id]
        }
        #expect(try await device.store.imageData(for: theirs.id) == png)
        #expect(try await device.store.stats(for: theirs.id) == stats)
        #expect(try await remote.imageData(for: mine.id) == png)

        // The older agreement of this iPad did not replace the newer one on the profile.
        let stored: [StoredConsent] = try await client.from("profiles").select("consent_version").eq("id", value: existingID).execute().value
        #expect(stored.first?.consentVersion == 2)
    }
}
