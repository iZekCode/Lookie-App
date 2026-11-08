//
//  AppleCredential.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// The proof Apple gave for one sign-in, kept briefly so a second step can use it.
nonisolated struct AppleCredential: Equatable, Sendable {
    let idToken: String
    let nonce: String
}
