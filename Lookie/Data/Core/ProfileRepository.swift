//
//  ProfileRepository.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation

// The account's profile, which stores the parent's agreement and the child's nickname.
nonisolated protocol ProfileRepository: Sendable {
    // Saves this agreement unless the profile already has this version or a newer one.
    func record(_ consent: ConsentRecord, for userID: UUID) async throws
    // The nickname saved online, or nil when there is none.
    func nickname(for userID: UUID) async throws -> String?
    // Saves the nickname online; nil clears it.
    func setNickname(_ nickname: String?, for userID: UUID) async throws
}
