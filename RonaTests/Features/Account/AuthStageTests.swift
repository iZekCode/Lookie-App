//
//  AuthStageTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Testing
@testable import Rona

@MainActor
struct AuthStageTests {
    private struct Offline: Error {}

    private let userID = UUID()
    private let agreement = ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 1_000), version: 1)

    private var anonymous: AuthState { .signedIn(userID: userID, isAnonymous: true) }

    private func makeStage(
        restored: Result<AuthState, Error> = .success(.signedOut),
        signedIn: Result<AuthState, Error>? = nil,
        profileFails: Bool = false
    ) -> (AuthStage, FakeAuth, FakeProfiles) {
        let service = FakeAuth(restored: restored, signedIn: signedIn ?? .success(anonymous))
        let profiles = FakeProfiles(fails: profileFails)
        return (AuthStage(service: service, profiles: profiles), service, profiles)
    }

    private actor CallCounter {
        private(set) var count = 0
        func bump() { count += 1 }
    }

    @Test func nothingHappensBeforeConsent() async {
        let (stage, service, profiles) = makeStage()

        await stage.start(agreement: nil)

        #expect(stage.state == .signedOut)
        #expect(await service.restoreCalls == 0)
        #expect(await service.signInCalls == 0)
        #expect(await profiles.recorded.isEmpty)
    }

    @Test func consentWithoutASessionSignsInAnonymouslyAndRecordsTheConsent() async {
        let (stage, service, profiles) = makeStage()

        await stage.start(agreement: agreement)

        #expect(stage.state == anonymous)
        #expect(await service.signInCalls == 1)
        #expect(await profiles.recorded == [.init(userID: userID, consent: agreement)])
        #expect(!stage.failed)
    }

    @Test func aSavedSessionIsRestoredWithoutANewSignIn() async {
        let saved = AuthState.signedIn(userID: userID, isAnonymous: false)
        let (stage, service, profiles) = makeStage(restored: .success(saved))

        await stage.start(agreement: agreement)

        #expect(stage.state == saved)
        #expect(await service.signInCalls == 0)
        #expect(await profiles.recorded.count == 1)
    }

    @Test func aFailedRestoreDoesNotCreateANewAnonymousUser() async {
        let (stage, service, profiles) = makeStage(restored: .failure(Offline()))

        await stage.start(agreement: agreement)

        #expect(stage.state == .signedOut)
        #expect(stage.failed)
        #expect(await service.signInCalls == 0)
        #expect(await profiles.recorded.isEmpty)
    }

    @Test func aFailedSignInIsReportedAndCanBeRetried() async {
        let (stage, service, profiles) = makeStage(signedIn: .failure(Offline()))

        await stage.start(agreement: agreement)
        #expect(stage.state == .signedOut)
        #expect(stage.failed)

        await service.setSignIn(.success(anonymous))
        await stage.start(agreement: agreement)
        #expect(stage.state == anonymous)
        #expect(!stage.failed)
        #expect(await profiles.recorded.count == 1)
    }

    @Test func aFailedProfileWriteKeepsTheSignInAndRetriesTheWriteOnly() async {
        let (stage, service, profiles) = makeStage(profileFails: true)

        await stage.start(agreement: agreement)
        #expect(stage.state == anonymous)
        #expect(stage.failed)

        await profiles.setFails(false)
        await stage.start(agreement: agreement)
        #expect(!stage.failed)
        #expect(await service.signInCalls == 1)
        #expect(await profiles.recorded.count == 1)
    }

    @Test func startingAgainWithTheSameConsentDoesNothing() async {
        let (stage, service, profiles) = makeStage()

        await stage.start(agreement: agreement)
        await stage.start(agreement: agreement)

        #expect(await service.signInCalls == 1)
        #expect(await service.restoreCalls == 1)
        #expect(await profiles.recorded.count == 1)
    }

    @Test func theStageIsReadyOnlyOnceSignedInAndTheProfileIsRecorded() async {
        let (stage, _, profiles) = makeStage(profileFails: true)
        #expect(!stage.isReady)

        await stage.start(agreement: agreement)
        #expect(!stage.isReady)

        await profiles.setFails(false)
        await stage.start(agreement: agreement)
        #expect(stage.isReady)
    }

    @Test func theStageIsNotReadyWithoutASession() async {
        let (stage, _, _) = makeStage(restored: .failure(Offline()))

        await stage.start(agreement: agreement)

        #expect(!stage.isReady)
    }

    @Test func linkingAppleKeepsTheSameUserAndMarksItNotAnonymous() async throws {
        let (stage, service, _) = makeStage()
        await stage.start(agreement: agreement)
        await service.setLink(.success(.signedIn(userID: userID, isAnonymous: false)))

        try await stage.linkApple(idToken: "token", nonce: "nonce")

        #expect(stage.state == .signedIn(userID: userID, isAnonymous: false))
        #expect(await service.linked == [.init(idToken: "token", nonce: "nonce")])
    }

    @Test func linkingAnAppleAccountThatIsTakenFailsAndKeepsTheAnonymousUser() async {
        let (stage, service, _) = makeStage()
        await stage.start(agreement: agreement)
        await service.setLink(.failure(AccountLinkError.alreadyUsed))

        await #expect(throws: AccountLinkError.alreadyUsed) {
            try await stage.linkApple(idToken: "token", nonce: "nonce")
        }
        #expect(stage.state == anonymous)
    }

    // MARK: signing in to an existing account

    private let existingID = UUID()
    private var existing: AuthState { .signedIn(userID: existingID, isAnonymous: false) }

    private actor Steps {
        private(set) var log: [String] = []
        func add(_ step: String) { log.append(step) }
    }

    private func makeSwitchingStage(steps: Steps? = nil) async -> (AuthStage, FakeAuth, FakeProfiles) {
        let steps = steps ?? Steps()
        let profiles = FakeProfiles()
        let service = FakeAuth(restored: .success(.signedOut), signedIn: .success(anonymous))
        let stage = AuthStage(service: service, profiles: profiles,
                              pauseBackup: { await steps.add("pause") },
                              forgetBackupState: { await steps.add("forget") },
                              resumeBackup: { await steps.add("resume") })
        await stage.start(agreement: agreement)
        return (stage, service, profiles)
    }

    @Test func aTakenAppleAccountOffersToSignInToIt() async {
        let (stage, service, _) = await makeSwitchingStage()
        await service.setLink(.failure(AccountLinkError.alreadyUsed))

        await #expect(throws: AccountLinkError.alreadyUsed) {
            try await stage.linkApple(idToken: "token", nonce: "nonce")
        }

        #expect(stage.existingAccountOffer == AppleCredential(idToken: "token", nonce: "nonce"))
        stage.dismissExistingAccountOffer()
        #expect(stage.existingAccountOffer == nil)
    }

    @Test func signingInToTheExistingAccountSwitchesUserForgetsTheBackupAndResumesIt() async throws {
        let steps = Steps()
        let (stage, service, profiles) = await makeSwitchingStage(steps: steps)
        await service.setLink(.failure(AccountLinkError.alreadyUsed))
        await service.setAppleSignIn(.success(existing))
        try? await stage.linkApple(idToken: "token", nonce: "nonce")

        try await stage.signInToExistingAccount()

        #expect(stage.state == existing)
        #expect(stage.isReady)
        #expect(stage.existingAccountOffer == nil)
        #expect(await service.signedInWithApple == [.init(idToken: "token", nonce: "nonce")])
        #expect(await steps.log == ["pause", "forget", "resume"])
        #expect(await profiles.recorded.map(\.userID) == [userID, existingID])
        #expect(await profiles.recorded.last?.consent == agreement)
    }

    @Test func aFailedSignInKeepsTheGuestAndTheBackupRunning() async {
        let steps = Steps()
        let (stage, service, _) = await makeSwitchingStage(steps: steps)
        await service.setLink(.failure(AccountLinkError.alreadyUsed))
        await service.setAppleSignIn(.failure(Offline()))
        try? await stage.linkApple(idToken: "token", nonce: "nonce")

        await #expect(throws: Offline.self) { try await stage.signInToExistingAccount() }

        #expect(stage.state == anonymous)
        #expect(stage.isReady)
        #expect(stage.existingAccountOffer != nil)
        #expect(await steps.log == ["pause", "resume"])
    }

    @Test func aSecondTapWhileSigningInDoesNothing() async throws {
        let steps = Steps()
        let (stage, service, _) = await makeSwitchingStage(steps: steps)
        await service.setLink(.failure(AccountLinkError.alreadyUsed))
        await service.setAppleSignIn(.success(existing))
        try? await stage.linkApple(idToken: "token", nonce: "nonce")

        async let first: Void = stage.signInToExistingAccount()
        async let second: Void = stage.signInToExistingAccount()
        _ = try await (first, second)

        #expect(await service.signedInWithApple.count == 1)
        #expect(await steps.log == ["pause", "forget", "resume"])
        #expect(stage.state == existing)
    }

    @Test func withoutAnAgreementNothingIsSignedIn() async {
        let service = FakeAuth(restored: .success(.signedOut), signedIn: .success(anonymous))
        let stage = AuthStage(service: service, profiles: FakeProfiles())
        await service.setLink(.failure(AccountLinkError.alreadyUsed))
        try? await stage.linkApple(idToken: "token", nonce: "nonce")

        await #expect(throws: AccountLinkError.consentRequired) { try await stage.signInToExistingAccount() }

        #expect(await service.signedInWithApple.isEmpty)
    }

    @Test func withoutAnOfferNothingHappens() async throws {
        let (stage, service, _) = await makeSwitchingStage()

        try await stage.signInToExistingAccount()

        #expect(await service.signedInWithApple.isEmpty)
        #expect(stage.state == anonymous)
    }

    @Test func anAccountThatIsAlreadyLinkedDoesNotSwitch() async {
        let service = FakeAuth(restored: .success(.signedIn(userID: userID, isAnonymous: false)), signedIn: .success(anonymous))
        let stage = AuthStage(service: service, profiles: FakeProfiles())
        await stage.start(agreement: agreement)
        await service.setLink(.failure(AccountLinkError.alreadyUsed))
        try? await stage.linkApple(idToken: "token", nonce: "nonce")

        await #expect(throws: AccountLinkError.notAGuest) { try await stage.signInToExistingAccount() }

        #expect(await service.signedInWithApple.isEmpty)
    }

    @Test func ifTheProfileCannotBeSavedAfterSwitchingTheBackupWaitsAndTheNextStartRetries() async throws {
        let steps = Steps()
        let (stage, service, profiles) = await makeSwitchingStage(steps: steps)
        await service.setLink(.failure(AccountLinkError.alreadyUsed))
        await service.setAppleSignIn(.success(existing))
        try? await stage.linkApple(idToken: "token", nonce: "nonce")
        await profiles.setFails(true)

        try await stage.signInToExistingAccount()

        #expect(stage.state == existing)
        #expect(!stage.isReady)
        #expect(stage.failed)
        #expect(await steps.log == ["pause", "forget"])

        await profiles.setFails(false)
        await stage.start(agreement: agreement)
        #expect(stage.isReady)
        #expect(await profiles.recorded.map(\.userID) == [userID, existingID])
    }

    @Test func aNewConsentVersionIsRecordedWithoutSigningInAgain() async {
        let (stage, service, profiles) = makeStage()
        await stage.start(agreement: agreement)

        let newer = ConsentRecord(acceptedAt: Date(timeIntervalSince1970: 2_000), version: 2)
        await stage.start(agreement: newer)

        #expect(await service.signInCalls == 1)
        #expect(await profiles.recorded.map(\.consent) == [agreement, newer])
    }

    @Test func deletingTheAccountSignsOutAndClearsThisIPad() async throws {
        let wipes = CallCounter()
        let service = FakeAuth(restored: .success(.signedOut), signedIn: .success(anonymous))
        let stage = AuthStage(service: service, profiles: FakeProfiles(fails: false)) { await wipes.bump() }
        await stage.start(agreement: agreement)

        try await stage.deleteAccount()

        #expect(stage.state == .signedOut)
        #expect(!stage.isReady)
        #expect(stage.accountsDeleted == 1)
        #expect(await service.deleteCalls == 1)
        #expect(await wipes.count == 1)
    }

    @Test func aFailedDeleteChangesNothing() async {
        let wipes = CallCounter()
        let service = FakeAuth(restored: .success(.signedOut), signedIn: .success(anonymous))
        let stage = AuthStage(service: service, profiles: FakeProfiles(fails: false)) { await wipes.bump() }
        await stage.start(agreement: agreement)
        await service.setDelete(.failure(Offline()))

        await #expect(throws: Offline.self) { try await stage.deleteAccount() }

        #expect(stage.state == anonymous)
        #expect(stage.isReady)
        #expect(stage.accountsDeleted == 0)
        #expect(await wipes.count == 0)
    }

    @Test func afterDeletingANewConsentCreatesAFreshUserAndRecordsIt() async throws {
        let service = FakeAuth(restored: .success(.signedOut), signedIn: .success(anonymous))
        let profiles = FakeProfiles(fails: false)
        let stage = AuthStage(service: service, profiles: profiles)
        await stage.start(agreement: agreement)
        try await stage.deleteAccount()

        await stage.start(agreement: agreement)

        #expect(await service.signInCalls == 2)
        #expect(await profiles.recorded.count == 2)
    }
}

// A pretend login that answers what the test tells it and counts its calls.
actor FakeAuth: AuthService {
    private let restored: Result<AuthState, Error>
    private var signedIn: Result<AuthState, Error>
    private(set) var restoreCalls = 0
    private(set) var signInCalls = 0
    private(set) var deleteCalls = 0

    init(restored: Result<AuthState, Error>, signedIn: Result<AuthState, Error>) {
        self.restored = restored
        self.signedIn = signedIn
    }

    struct Link: Equatable {
        let idToken: String
        let nonce: String
    }

    private var linkResult: Result<AuthState, Error> = .failure(URLError(.badServerResponse))
    private var deleteResult: Result<Void, Error> = .success(())
    private(set) var linked: [Link] = []
    private var appleSignInResult: Result<AuthState, Error> = .failure(URLError(.badServerResponse))
    private(set) var signedInWithApple: [Link] = []

    func setSignIn(_ result: Result<AuthState, Error>) { signedIn = result }
    func setLink(_ result: Result<AuthState, Error>) { linkResult = result }
    func setAppleSignIn(_ result: Result<AuthState, Error>) { appleSignInResult = result }
    func setDelete(_ result: Result<Void, Error>) { deleteResult = result }

    func restore() async throws -> AuthState {
        restoreCalls += 1
        return try restored.get()
    }

    func signInAnonymously() async throws -> AuthState {
        signInCalls += 1
        return try signedIn.get()
    }

    func linkApple(idToken: String, nonce: String) async throws -> AuthState {
        linked.append(Link(idToken: idToken, nonce: nonce))
        return try linkResult.get()
    }

    func signInWithApple(idToken: String, nonce: String) async throws -> AuthState {
        signedInWithApple.append(Link(idToken: idToken, nonce: nonce))
        return try appleSignInResult.get()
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
    private(set) var recorded: [Entry] = []

    init(fails: Bool = false) { self.fails = fails }

    func setFails(_ value: Bool) { fails = value }

    func record(_ consent: ConsentRecord, for userID: UUID) async throws {
        if fails { throw URLError(.notConnectedToInternet) }
        recorded.append(Entry(userID: userID, consent: consent))
    }
}
