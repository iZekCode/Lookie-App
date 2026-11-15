//
//  AuthState.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation

// Who the app is logged in as; nobody (a guest who stays on the iPad) until the parent signs in with Apple.
nonisolated enum AuthState: Equatable, Sendable {
    case signedOut
    case signedIn(userID: UUID)
}
