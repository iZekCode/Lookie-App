//
//  AuthStage+Preview.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation

// A signed-out stage for the SwiftUI previews. It is not behind DEBUG because the previews are also compiled for a Release archive.
extension AuthStage {
    static var preview: AuthStage {
        AuthStage(service: PreviewAuth(), profiles: PreviewProfiles())
    }
}

private struct PreviewAuth: AuthService {
    func restore() async throws -> AuthState { .signedOut }
    func signInWithApple(idToken: String, nonce: String) async throws -> AuthState { .signedOut }
    func signOut() async throws {}
    func deleteAccount() async throws {}
}

private struct PreviewProfiles: ProfileRepository {
    func record(_ consent: ConsentRecord, for userID: UUID) async throws {}
    func nickname(for userID: UUID) async throws -> String? { nil }
    func setNickname(_ nickname: String?, for userID: UUID) async throws {}
}
