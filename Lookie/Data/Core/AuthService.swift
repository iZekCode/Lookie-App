//
//  AuthService.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

// What the app needs to log in; SupabaseAuthService does the real work.
nonisolated protocol AuthService: Sendable {
    // Picks up the last login, or says nobody is logged in.
    func restore() async throws -> AuthState
    // Logs in with Apple; a new Apple ID gets a new account, a known one gets its account back.
    func signInWithApple(idToken: String, nonce: String) async throws -> AuthState
    // Forgets the login on this iPad only.
    func signOut() async throws
    // Deletes the account and everything saved online.
    func deleteAccount() async throws
}
