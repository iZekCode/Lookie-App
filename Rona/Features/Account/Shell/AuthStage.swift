//
//  AuthStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Observation

// Logs in after the parent agrees and saves that agreement, without ever holding up the pages.
@Observable
final class AuthStage {
    private(set) var state: AuthState = .signedOut
    private(set) var failed = false
    private(set) var isReady = false
    private(set) var accountsDeleted = 0
    private(set) var existingAccountOffer: AppleCredential?
    private(set) var isSwitching = false

    @ObservationIgnored private let service: any AuthService
    @ObservationIgnored private let profiles: any ProfileRepository
    @ObservationIgnored private var running = false
    @ObservationIgnored private var recordedVersion: Int?
    @ObservationIgnored private let clearLocalData: @Sendable () async -> Void
    @ObservationIgnored private let pauseBackup: @Sendable () async -> Void
    @ObservationIgnored private let forgetBackupState: @Sendable () async -> Void
    @ObservationIgnored private let resumeBackup: @Sendable () async -> Void
    @ObservationIgnored private var agreement: ConsentRecord?

    init(service: any AuthService, profiles: any ProfileRepository,
         pauseBackup: @escaping @Sendable () async -> Void = {},
         forgetBackupState: @escaping @Sendable () async -> Void = {},
         resumeBackup: @escaping @Sendable () async -> Void = {},
         clearLocalData: @escaping @Sendable () async -> Void = {}) {
        self.service = service
        self.profiles = profiles
        self.clearLocalData = clearLocalData
        self.pauseBackup = pauseBackup
        self.forgetBackupState = forgetBackupState
        self.resumeBackup = resumeBackup
    }

    // Connects an Apple account; fails with alreadyUsed if that Apple account is taken, and then offers to sign in to it.
    func linkApple(idToken: String, nonce: String) async throws {
        do {
            state = try await service.linkApple(idToken: idToken, nonce: nonce)
            existingAccountOffer = nil
        } catch AccountLinkError.alreadyUsed {
            existingAccountOffer = AppleCredential(idToken: idToken, nonce: nonce)
            throw AccountLinkError.alreadyUsed
        }
    }

    // The parent decided not to sign in to the existing account.
    func dismissExistingAccountOffer() {
        existingAccountOffer = nil
    }

    // Leaves the guest and logs in to the existing account of the offered Apple ID; the paintings on this iPad stay and
    // are backed up to that account. A failure keeps the guest login, and a second tap while it runs does nothing.
    func signInToExistingAccount() async throws {
        guard !isSwitching, let offer = existingAccountOffer else { return }
        guard let agreement else { throw AccountLinkError.consentRequired }
        guard case .signedIn(_, isAnonymous: true) = state else { throw AccountLinkError.notAGuest }
        isSwitching = true
        defer { isSwitching = false }
        let wasReady = isReady
        await pauseBackup()
        let signedIn: AuthState
        do {
            signedIn = try await service.signInWithApple(idToken: offer.idToken, nonce: offer.nonce)
        } catch {
            if wasReady { await resumeBackup() }
            throw error
        }
        await forgetBackupState()
        existingAccountOffer = nil
        state = signedIn
        isReady = false
        recordedVersion = nil
        await recordAgreement(agreement)
        if isReady { await resumeBackup() }
    }

    // Erases the account online, then the paintings on this iPad; if the server fails, nothing here changes.
    func deleteAccount() async throws {
        try await service.deleteAccount()
        state = .signedOut
        isReady = false
        recordedVersion = nil
        agreement = nil
        existingAccountOffer = nil
        await clearLocalData()
        accountsDeleted += 1
    }

    // Logs in and saves the agreement; safe to call again, and a failed login never creates a new user.
    func start(agreement: ConsentRecord?) async {
        guard let agreement, !running else { return }
        self.agreement = agreement
        running = true
        defer { running = false }
        do {
            if state == .signedOut {
                let current = try await service.restore()
                switch AuthPlan.nextStep(needsConsent: false, state: current) {
                case .waitForConsent:
                    return
                case .signInAnonymously:
                    state = try await service.signInAnonymously()
                case .ready:
                    state = current
                }
            }
            try await recordIfNeeded(agreement)
            isReady = state != .signedOut
            failed = false
        } catch {
            failed = true
        }
    }

    // Saves the agreement for the new account; when that fails the app is not ready and the next start tries again.
    private func recordAgreement(_ agreement: ConsentRecord) async {
        do {
            try await recordIfNeeded(agreement)
            isReady = true
            failed = false
        } catch {
            failed = true
        }
    }

    private func recordIfNeeded(_ agreement: ConsentRecord) async throws {
        if case .signedIn(let userID, _) = state, recordedVersion != agreement.version {
            try await profiles.record(agreement, for: userID)
            recordedVersion = agreement.version
        }
    }
}
