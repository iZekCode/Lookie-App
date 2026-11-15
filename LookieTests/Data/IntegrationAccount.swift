//
//  IntegrationAccount.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Supabase

// Makes a throwaway account on the local Supabase with an email and a password, because anonymous sign-ins are off and a real Apple token cannot be made in a test.
enum IntegrationAccount {
    private struct NoSession: Error {}

    // Creates the account and leaves the client signed in to it; the local stack does not ask for email confirmation.
    static func makeUser(_ client: SupabaseClient) async throws -> UUID {
        let response = try await client.auth.signUp(email: "test-\(UUID().uuidString.lowercased())@lookie.test",
                                                    password: "test-password-\(UUID().uuidString)")
        guard response.session != nil else { throw NoSession() }
        return response.user.id
    }
}
