//
//  SupabaseProfileRepository.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Supabase

// Saves the profile online; each user can only change their own.
nonisolated struct SupabaseProfileRepository: ProfileRepository {
    let client: SupabaseClient

    private struct StoredConsent: Decodable {
        let consentVersion: Int

        enum CodingKeys: String, CodingKey { case consentVersion = "consent_version" }
    }

    private struct Row: Encodable {
        let id: UUID
        let consentedAt: Date
        let consentVersion: Int

        enum CodingKeys: String, CodingKey {
            case id
            case consentedAt = "consented_at"
            case consentVersion = "consent_version"
        }
    }

    private struct StoredNickname: Decodable {
        let nickname: String?
    }

    // Always sends the key, so a nil nickname clears the column instead of being left out.
    private struct NicknameUpdate: Encodable {
        let nickname: String?

        enum CodingKeys: String, CodingKey { case nickname }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(nickname, forKey: .nickname)
        }
    }

    func record(_ consent: ConsentRecord, for userID: UUID) async throws {
        let stored: [StoredConsent] = try await client.from("profiles")
            .select("consent_version")
            .eq("id", value: userID)
            .execute()
            .value
        guard ConsentPolicy.needsProfileUpdate(storedVersion: stored.first?.consentVersion,
                                               agreedVersion: consent.version) else { return }
        let row = Row(id: userID, consentedAt: consent.acceptedAt, consentVersion: consent.version)
        try await client.from("profiles").upsert(row, onConflict: "id").execute()
    }

    func nickname(for userID: UUID) async throws -> String? {
        let rows: [StoredNickname] = try await client.from("profiles")
            .select("nickname")
            .eq("id", value: userID)
            .execute()
            .value
        return rows.first?.nickname
    }

    func setNickname(_ nickname: String?, for userID: UUID) async throws {
        try await client.from("profiles")
            .update(NicknameUpdate(nickname: nickname))
            .eq("id", value: userID)
            .execute()
    }
}
