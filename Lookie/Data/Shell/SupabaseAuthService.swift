//
//  SupabaseAuthService.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Supabase

// Logs in through Supabase and keeps the login safely on the iPad.
nonisolated struct SupabaseAuthService: AuthService {
    let client: SupabaseClient

    func restore() async throws -> AuthState {
        do {
            return Self.state(of: try await client.auth.session)
        } catch AuthError.sessionMissing {
            return .signedOut
        }
    }

    func signInWithApple(idToken: String, nonce: String) async throws -> AuthState {
        let credentials = OpenIDConnectCredentials(provider: .apple, idToken: idToken, nonce: nonce)
        return Self.state(of: try await client.auth.signInWithIdToken(credentials: credentials))
    }

    func signOut() async throws {
        try await client.auth.signOut(scope: .local)
    }

    func deleteAccount() async throws {
        try await client.functions.invoke("delete-account")
        try? await client.auth.signOut(scope: .local)
    }

    func uploadCredentials() async throws -> BackgroundImageUploader.Credentials {
        let session = try await client.auth.session
        return .init(userID: session.user.id, accessToken: session.accessToken)
    }

    private static func state(of session: Session) -> AuthState {
        .signedIn(userID: session.user.id)
    }
}
