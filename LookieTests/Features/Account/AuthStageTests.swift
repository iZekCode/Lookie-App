//
//  AuthStageTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct AuthStageTests {
    private struct Offline: Error {}

    private let userID = UUID()
    private let agreement = ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1)

    private var signedIn: AuthState { .signedIn(userID: userID) }

    private actor Steps {
        private(set) var log: [String] = []
        func add(_ step: String) { log.append(step) }
        func count(_ step: String) -> Int { log.filter { $0 == step }.count }
    }

    private func makeStage(
        restored: Result<AuthState, Error> = .success(.signedOut),
        apple: Result<AuthState, Error>? = nil,
        profileFails: Bool = false,
        backupFinishes: Bool = true,
        steps: Steps = Steps()
    ) -> (AuthStage, FakeAuth, FakeProfiles, Steps) {
        let service = FakeAuth(restored: restored, apple: apple ?? .success(signedIn))
        let profiles = FakeProfiles(fails: profileFails)
        let stage = AuthStage(service: service, profiles: profiles,
                              forgetBackupState: { await steps.add("forget") },
                              finishBackup: {
                                  await steps.add("finish")
                                  return backupFinishes
                              },
                              clearLocalData: { await steps.add("clear") })
        return (stage, service, profiles, steps)
    }

    // MARK: guest

    @Test func nothingHappensBeforeConsent() async {
        let (stage, service, profiles, _) = makeStage()

        await stage.start(agreement: nil)

        #expect(stage.state == .signedOut)
        #expect(await service.restoreCalls == 0)
        #expect(await profiles.recorded.isEmpty)
    }

    @Test func aGuestStaysSignedOutAndNothingIsCreatedOnline() async {
        let (stage, service, profiles, _) = makeStage()

        await stage.start(agreement: agreement)

        #expect(stage.state == .signedOut)
        #expect(!stage.isReady)
        #expect(!stage.failed)
        #expect(await service.appleCalls.isEmpty)
        #expect(await profiles.recorded.isEmpty)
    }

    @Test func aSavedSessionIsRestoredAndTheAgreementIsRecorded() async {
        let (stage, _, profiles, _) = makeStage(restored: .success(signedIn))

        await stage.start(agreement: agreement)

        #expect(stage.state == signedIn)
        #expect(stage.isReady)
        #expect(await profiles.recorded == [.init(userID: userID, consent: agreement)])
    }

    @Test func aFailedRestoreIsReportedAndNotReady() async {
        let (stage, _, profiles, _) = makeStage(restored: .failure(Offline()))

        await stage.start(agreement: agreement)

        #expect(stage.state == .signedOut)
        #expect(stage.failed)
        #expect(!stage.isReady)
        #expect(await profiles.recorded.isEmpty)
    }

    @Test func aFailedProfileWriteKeepsTheSessionAndRetriesTheWriteOnly() async {
        let (stage, service, profiles, _) = makeStage(restored: .success(signedIn), profileFails: true)

        await stage.start(agreement: agreement)
        #expect(stage.state == signedIn)
        #expect(stage.failed)
        #expect(!stage.isReady)

        await profiles.setFails(false)
        await stage.start(agreement: agreement)
        #expect(!stage.failed)
        #expect(stage.isReady)
        #expect(await service.restoreCalls == 1)
        #expect(await profiles.recorded.count == 1)
    }

    @Test func aNewConsentVersionIsRecordedWithoutRestoringAgain() async {
        let (stage, service, profiles, _) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)

        let newer = ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 2_000), version: 2)
        await stage.start(agreement: newer)

        #expect(await service.restoreCalls == 1)
        #expect(await profiles.recorded.map(\.consent) == [agreement, newer])
    }

    // MARK: sign in with Apple

    @Test func signingInMakesTheStageReadyAndRecordsTheAgreementAfterForgettingTheBackup() async throws {
        let (stage, service, profiles, steps) = makeStage()
        await stage.start(agreement: agreement)

        try await stage.signInWithApple(idToken: "token", nonce: "nonce")

        #expect(stage.state == signedIn)
        #expect(stage.isReady)
        #expect(!stage.failed)
        #expect(await service.appleCalls == [.init(idToken: "token", nonce: "nonce")])
        #expect(await steps.log == ["forget"])
        #expect(await profiles.recorded == [.init(userID: userID, consent: agreement)])
    }

    @Test func signingInWithoutAnAgreementFailsAndCallsNothing() async {
        let (stage, service, _, _) = makeStage()

        await #expect(throws: AccountError.consentRequired) {
            try await stage.signInWithApple(idToken: "token", nonce: "nonce")
        }

        #expect(await service.appleCalls.isEmpty)
        #expect(stage.state == .signedOut)
    }

    @Test func aFailedSignInKeepsTheGuestAndTheBackupState() async {
        let (stage, _, _, steps) = makeStage(apple: .failure(Offline()))
        await stage.start(agreement: agreement)

        await #expect(throws: Offline.self) { try await stage.signInWithApple(idToken: "token", nonce: "nonce") }

        #expect(stage.state == .signedOut)
        #expect(!stage.isReady)
        #expect(await steps.log.isEmpty)
    }

    @Test func aSecondTapWhileSigningInDoesNothing() async throws {
        let (stage, service, _, steps) = makeStage()
        await stage.start(agreement: agreement)

        async let first: Void = stage.signInWithApple(idToken: "token", nonce: "nonce")
        async let second: Void = stage.signInWithApple(idToken: "token", nonce: "nonce")
        _ = try await (first, second)

        #expect(await service.appleCalls.count == 1)
        #expect(await steps.count("forget") == 1)
    }

    @Test func signingInAgainWhileSignedInDoesNothing() async throws {
        let (stage, service, _, _) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)

        try await stage.signInWithApple(idToken: "token", nonce: "nonce")

        #expect(await service.appleCalls.isEmpty)
    }

    @Test func ifTheProfileCannotBeSavedAfterSigningInTheStageWaitsAndTheNextStartRetries() async throws {
        let (stage, service, profiles, _) = makeStage(profileFails: true)
        await stage.start(agreement: agreement)

        try await stage.signInWithApple(idToken: "token", nonce: "nonce")

        #expect(stage.state == signedIn)
        #expect(!stage.isReady)
        #expect(stage.failed)

        await profiles.setFails(false)
        await stage.start(agreement: agreement)
        #expect(stage.isReady)
        #expect(await service.appleCalls.count == 1)
        #expect(await profiles.recorded.count == 1)
    }

    // MARK: sign out

    @Test func signingOutFinishesTheBackupThenLeavesAndEmptiesThisIPad() async throws {
        let (stage, service, _, steps) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)
        await stage.setNickname("Bintang")

        try await stage.signOut()

        #expect(stage.state == .signedOut)
        #expect(!stage.isReady)
        #expect(await service.signOutCalls == 1)
        #expect(await steps.log == ["finish", "clear"])
        #expect(stage.nickname.value == nil)
    }

    @Test func signingOutIsRefusedWhenTheBackupCannotFinishAndNothingChanges() async {
        let (stage, service, _, steps) = makeStage(restored: .success(signedIn), backupFinishes: false)
        await stage.start(agreement: agreement)

        await #expect(throws: AccountError.backupNotFinished) { try await stage.signOut() }

        #expect(stage.state == signedIn)
        #expect(stage.isReady)
        #expect(await service.signOutCalls == 0)
        #expect(await steps.log == ["finish"])
    }

    @Test func signingOutWithForceLeavesEvenIfTheBackupCannotFinish() async throws {
        let (stage, service, _, steps) = makeStage(restored: .success(signedIn), backupFinishes: false)
        await stage.start(agreement: agreement)

        try await stage.signOut(force: true)

        #expect(stage.state == .signedOut)
        #expect(await service.signOutCalls == 1)
        #expect(await steps.log == ["clear"])
    }

    @Test func aFailedSignOutChangesNothing() async {
        let (stage, service, _, steps) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)
        await service.setSignOut(.failure(Offline()))

        await #expect(throws: Offline.self) { try await stage.signOut() }

        #expect(stage.state == signedIn)
        #expect(!(await steps.log.contains("clear")))
    }

    @Test func aGuestCannotSignOut() async throws {
        let (stage, service, _, steps) = makeStage()
        await stage.start(agreement: agreement)

        try await stage.signOut()

        #expect(await service.signOutCalls == 0)
        #expect(await steps.log.isEmpty)
    }

    @Test func afterSigningOutTheSameDeviceCanSignInToAnotherAccount() async throws {
        let (stage, service, profiles, _) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)
        try await stage.signOut()
        let other = UUID()
        await service.setApple(.success(.signedIn(userID: other)))

        try await stage.signInWithApple(idToken: "token", nonce: "nonce")

        #expect(stage.state == .signedIn(userID: other))
        #expect(await profiles.recorded.map(\.userID) == [userID, other])
    }

    // MARK: delete

    @Test func deletingTheAccountSignsOutAndClearsThisIPad() async throws {
        let (stage, service, _, steps) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)

        try await stage.deleteAccount()

        #expect(stage.state == .signedOut)
        #expect(!stage.isReady)
        #expect(stage.accountsDeleted == 1)
        #expect(await service.deleteCalls == 1)
        #expect(await steps.log == ["clear"])
    }

    @Test func aFailedDeleteChangesNothing() async {
        let (stage, service, _, steps) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)
        await service.setDelete(.failure(Offline()))

        await #expect(throws: Offline.self) { try await stage.deleteAccount() }

        #expect(stage.state == signedIn)
        #expect(stage.isReady)
        #expect(stage.accountsDeleted == 0)
        #expect(await steps.log.isEmpty)
    }

    @Test func afterDeletingTheStageStaysAGuestUntilTheParentSignsInAgain() async throws {
        let (stage, service, profiles, _) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)
        try await stage.deleteAccount()
        await service.setRestored(.success(.signedOut))

        await stage.start(agreement: agreement)

        #expect(stage.state == .signedOut)
        #expect(await profiles.recorded.count == 1)
    }

    // MARK: nickname

    @Test func aGuestsNicknameStaysOnTheIPadAndIsTidied() async {
        let (stage, _, profiles, _) = makeStage()
        await stage.start(agreement: agreement)

        await stage.setNickname("  Si   Kecil ")

        #expect(stage.nickname.value == "Si Kecil")
        #expect(!stage.nickname.needsPush)
        #expect(await profiles.nicknameWrites == 0)
    }

    @Test func aBlankNicknameClearsIt() async {
        let (stage, _, _, _) = makeStage()
        await stage.setNickname("Bintang")

        await stage.setNickname("   ")

        #expect(stage.nickname.value == nil)
    }

    @Test func aSignedInNicknameIsSavedOnline() async {
        let (stage, _, profiles, _) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)

        await stage.setNickname("Bintang")

        #expect(await profiles.nicknames[userID] == "Bintang")
        #expect(!stage.nickname.needsPush)
    }

    @Test func aNicknameThatCouldNotBeSentIsSentAtTheNextStart() async {
        let (stage, _, profiles, _) = makeStage(restored: .success(signedIn))
        await stage.start(agreement: agreement)
        await profiles.setNicknameFails(true)

        await stage.setNickname("Bintang")
        #expect(stage.nickname.value == "Bintang")
        #expect(stage.nickname.needsPush)

        await profiles.setNicknameFails(false)
        await stage.start(agreement: agreement)
        #expect(await profiles.nicknames[userID] == "Bintang")
        #expect(!stage.nickname.needsPush)
    }

    @Test func signingInSendsTheGuestsNicknameWhenTheAccountHasNone() async throws {
        let (stage, _, profiles, _) = makeStage()
        await stage.start(agreement: agreement)
        await stage.setNickname("Bintang")

        try await stage.signInWithApple(idToken: "token", nonce: "nonce")

        #expect(await profiles.nicknames[userID] == "Bintang")
    }

    @Test func signingInToAnAccountWithANicknameBringsItHere() async throws {
        let (stage, _, profiles, _) = makeStage()
        await profiles.seedNickname("Awan", for: userID)
        await stage.start(agreement: agreement)
        await stage.setNickname("Bintang")

        try await stage.signInWithApple(idToken: "token", nonce: "nonce")

        #expect(stage.nickname.value == "Awan")
        #expect(await profiles.nicknames[userID] == "Awan")
    }

    @Test func aNicknameTheServerCannotBeAskedForStaysAsItWas() async throws {
        let (stage, _, profiles, _) = makeStage(restored: .success(signedIn))
        await profiles.setNicknameFails(true)
        await stage.setNickname("Bintang")

        await stage.start(agreement: agreement)

        #expect(stage.nickname.value == "Bintang")
        #expect(stage.isReady)
    }
}

// A pretend login that answers what the test tells it and counts its calls.
actor FakeAuth: AuthService {
    struct AppleCall: Equatable {
        let idToken: String
        let nonce: String
    }

    private var restored: Result<AuthState, Error>
    private var apple: Result<AuthState, Error>
    private var signOutResult: Result<Void, Error> = .success(())
    private var deleteResult: Result<Void, Error> = .success(())
    private(set) var restoreCalls = 0
    private(set) var appleCalls: [AppleCall] = []
    private(set) var signOutCalls = 0
    private(set) var deleteCalls = 0

    init(restored: Result<AuthState, Error>, apple: Result<AuthState, Error>) {
        self.restored = restored
        self.apple = apple
    }

    func setRestored(_ result: Result<AuthState, Error>) { restored = result }
    func setApple(_ result: Result<AuthState, Error>) { apple = result }
    func setSignOut(_ result: Result<Void, Error>) { signOutResult = result }
    func setDelete(_ result: Result<Void, Error>) { deleteResult = result }

    func restore() async throws -> AuthState {
        restoreCalls += 1
        return try restored.get()
    }

    func signInWithApple(idToken: String, nonce: String) async throws -> AuthState {
        appleCalls.append(AppleCall(idToken: idToken, nonce: nonce))
        return try apple.get()
    }

    func signOut() async throws {
        signOutCalls += 1
        try signOutResult.get()
        restored = .success(.signedOut)
    }

    func deleteAccount() async throws {
        deleteCalls += 1
        try deleteResult.get()
    }
}

// A pretend profile store that remembers what it was asked to save.
actor FakeProfiles: ProfileRepository {
    struct Entry: Equatable {
        let userID: UUID
        let consent: ConsentRecord
    }

    private var fails: Bool
    private var nicknameFails = false
    private(set) var recorded: [Entry] = []
    private(set) var nicknames: [UUID: String] = [:]
    private(set) var nicknameWrites = 0

    init(fails: Bool = false) { self.fails = fails }

    func setFails(_ value: Bool) { fails = value }
    func setNicknameFails(_ value: Bool) { nicknameFails = value }
    func seedNickname(_ nickname: String, for userID: UUID) { nicknames[userID] = nickname }

    func record(_ consent: ConsentRecord, for userID: UUID) async throws {
        if fails { throw URLError(.notConnectedToInternet) }
        recorded.append(Entry(userID: userID, consent: consent))
    }

    func nickname(for userID: UUID) async throws -> String? {
        if nicknameFails { throw URLError(.notConnectedToInternet) }
        return nicknames[userID]
    }

    func setNickname(_ nickname: String?, for userID: UUID) async throws {
        if nicknameFails { throw URLError(.notConnectedToInternet) }
        nicknameWrites += 1
        nicknames[userID] = nickname
    }
}
