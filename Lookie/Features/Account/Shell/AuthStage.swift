//
//  AuthStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Observation

// Signs the parent in with Apple, signs out or deletes the account, and keeps the nickname; a guest stays local and nothing here ever holds up the pages.
@Observable
final class AuthStage {
    private(set) var state: AuthState = .signedOut
    private(set) var failed = false
    private(set) var isReady = false
    private(set) var accountsDeleted = 0
    private(set) var isBusy = false
    let nickname: NicknameStore

    @ObservationIgnored private let service: any AuthService
    @ObservationIgnored private let profiles: any ProfileRepository
    @ObservationIgnored private var running = false
    @ObservationIgnored private var recordedVersion: Int?
    @ObservationIgnored private var agreement: ConsentRecord?
    @ObservationIgnored private let forgetBackupState: @Sendable () async -> Void
    @ObservationIgnored private let finishBackup: @Sendable () async -> Bool
    @ObservationIgnored private let clearLocalData: @Sendable () async -> Void

    init(service: any AuthService, profiles: any ProfileRepository,
         nickname: NicknameStore = .temporary(),
         forgetBackupState: @escaping @Sendable () async -> Void = {},
         finishBackup: @escaping @Sendable () async -> Bool = { true },
         clearLocalData: @escaping @Sendable () async -> Void = {}) {
        self.service = service
        self.profiles = profiles
        self.nickname = nickname
        self.forgetBackupState = forgetBackupState
        self.finishBackup = finishBackup
        self.clearLocalData = clearLocalData
    }

    var isSignedIn: Bool { state != .signedOut }

    // Logs in with the Apple proof. The paintings on this iPad stay and are backed up to the account, and what the account already has is brought here.
    func signInWithApple(idToken: String, nonce: String) async throws {
        guard !isBusy, !isSignedIn else { return }
        guard let agreement else { throw AccountError.consentRequired }
        isBusy = true
        defer { isBusy = false }
        let signedIn = try await service.signInWithApple(idToken: idToken, nonce: nonce)
        // Whatever this iPad remembers about being backed up belongs to nobody now, so start the backup from scratch.
        await forgetBackupState()
        state = signedIn
        isReady = false
        recordedVersion = nil
        await finishSigningIn(agreement)
    }

    // Leaves the account after the backup is finished, and empties this iPad so the next child starts clean. A backup that cannot finish throws backupNotFinished, and the page may ask again with force.
    func signOut(force: Bool = false) async throws {
        guard !isBusy, isSignedIn else { return }
        isBusy = true
        defer { isBusy = false }
        if !force, !(await finishBackup()) { throw AccountError.backupNotFinished }
        try await service.signOut()
        reset()
        await clearLocalData()
    }

    // Erases the account online, then the paintings on this iPad; if the server fails, nothing here changes.
    func deleteAccount() async throws {
        try await service.deleteAccount()
        reset()
        agreement = nil
        await clearLocalData()
        accountsDeleted += 1
    }

    // Saves the nickname here, and online too when signed in; when the server cannot be reached the next start sends it.
    func setNickname(_ raw: String) async {
        let cleaned = Nickname.clean(raw)
        guard cleaned != nickname.value else { return }
        guard case .signedIn(let userID) = state else {
            nickname.set(cleaned, needsPush: false)
            return
        }
        nickname.set(cleaned, needsPush: true)
        if (try? await profiles.setNickname(cleaned, for: userID)) != nil { nickname.markPushed() }
    }

    // Picks up the saved login and saves the agreement and nickname; safe to call again, and it never creates an account.
    func start(agreement: ConsentRecord?) async {
        guard let agreement, !running else { return }
        self.agreement = agreement
        running = true
        defer { running = false }
        do {
            if state == .signedOut { state = try await service.restore() }
            guard case .signedIn(let userID) = state else {
                isReady = false
                failed = false
                return
            }
            try await recordIfNeeded(agreement)
            await syncNickname(for: userID)
            isReady = true
            failed = false
        } catch {
            failed = true
        }
    }

    // Saves the agreement for the account; when that fails the app is not ready and the next start tries again.
    private func finishSigningIn(_ agreement: ConsentRecord) async {
        guard case .signedIn(let userID) = state else { return }
        do {
            try await recordIfNeeded(agreement)
            await syncNickname(for: userID)
            isReady = true
            failed = false
        } catch {
            failed = true
        }
    }

    private func recordIfNeeded(_ agreement: ConsentRecord) async throws {
        if case .signedIn(let userID) = state, recordedVersion != agreement.version {
            try await profiles.record(agreement, for: userID)
            recordedVersion = agreement.version
        }
    }

    // An unsent change goes up; otherwise the online nickname wins, and a local one is sent when the account has none. A failure is retried at the next start.
    private func syncNickname(for userID: UUID) async {
        do {
            if nickname.needsPush {
                try await profiles.setNickname(nickname.value, for: userID)
                nickname.markPushed()
            } else if let online = try await profiles.nickname(for: userID) {
                nickname.set(online, needsPush: false)
            } else if let local = nickname.value {
                try await profiles.setNickname(local, for: userID)
            }
        } catch {}
    }

    private func reset() {
        state = .signedOut
        isReady = false
        recordedVersion = nil
        nickname.clear()
    }
}
