//
//  LinkAccountView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import AuthenticationServices
import SwiftUI

// For the parent: saves the paintings to an Apple account, without asking for a name or email.
struct LinkAccountView: View {
    let auth: AuthStage

    @Environment(\.dismiss) private var dismiss
    @State private var nonce = ""
    @State private var message: LocalizedStringKey?
    @State private var confirmDelete = false
    @State private var deleting = false
    @State private var signingIn = false

    var body: some View {
        ZStack {
            PageBackground()
            VStack(spacing: 24) {
                Text("Simpan akun")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                content
                if auth.existingAccountOffer != nil { existingAccountChoice }
                if let message {
                    Text(message)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                if case .signedIn(_, isAnonymous: false) = auth.state {
                    Button("Hapus akun", role: .destructive) { confirmDelete = true }
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .frame(minHeight: Theme.minTap)
                        .disabled(deleting)
                        .confirmationDialog("Hapus akun dan semua lukisan?",
                                            isPresented: $confirmDelete, titleVisibility: .visible) {
                            Button("Hapus", role: .destructive) { deleteAccount() }
                            Button("Batal", role: .cancel) {}
                        } message: {
                            Text("Tidak bisa dibatalkan.")
                        }
                }
                Button("Tutup") { dismiss() }
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .frame(minHeight: Theme.minTap)
            }
            .padding(40)
            .frame(maxWidth: 640)
        }
    }

    @ViewBuilder private var content: some View {
        switch auth.state {
        case .signedIn(_, isAnonymous: false):
            Label("Akun sudah tersimpan di Apple", systemImage: "checkmark.seal.fill")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
        case .signedIn(_, isAnonymous: true):
            Text("Masuk dengan Apple supaya lukisan tidak hilang kalau iPad diganti.")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            SignInWithAppleButton(.continue, onRequest: prepare, onCompletion: finish)
                .frame(height: 64)
                .frame(maxWidth: 360)
        case .signedOut:
            Text("Belum tersambung. Coba lagi nanti.")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
        }
    }

    // Shown after the Apple account turned out to be used already: sign in to it, or stay as a guest.
    private var existingAccountChoice: some View {
        VStack(spacing: 16) {
            Text("Akun Apple ini sudah punya lukisan. Lukisan di iPad ini ikut disimpan ke sana.")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Button("Masuk ke akun ini") { signInToExisting() }
                .font(.system(size: 26, weight: .black, design: .rounded))
                .buttonStyle(.borderedProminent)
                .frame(minHeight: Theme.minTap)
                .disabled(signingIn)
            Button("Batal") { auth.dismissExistingAccountOffer() }
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .frame(minHeight: Theme.minTap)
                .disabled(signingIn)
        }
    }

    private func signInToExisting() {
        signingIn = true
        message = nil
        Task {
            do {
                try await auth.signInToExistingAccount()
            } catch {
                message = "Gagal masuk. Coba lagi nanti."
            }
            signingIn = false
        }
    }

    private func prepare(_ request: ASAuthorizationAppleIDRequest) {
        message = nil
        auth.dismissExistingAccountOffer()
        nonce = AppleNonce.make()
        request.requestedScopes = []
        request.nonce = AppleNonce.sha256(nonce)
    }

    private func finish(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled { message = "Gagal masuk dengan Apple." }
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let data = credential.identityToken, let token = String(data: data, encoding: .utf8) else {
                message = "Gagal masuk dengan Apple."
                return
            }
            let nonce = nonce
            Task {
                do {
                    try await auth.linkApple(idToken: token, nonce: nonce)
                } catch AccountLinkError.alreadyUsed {
                    message = nil
                } catch {
                    message = "Gagal menyimpan akun. Coba lagi nanti."
                }
            }
        }
    }

    // Deletes the account after the parent confirms; shows a message if the server says no.
    private func deleteAccount() {
        deleting = true
        message = nil
        Task {
            do {
                try await auth.deleteAccount()
            } catch {
                message = "Gagal menghapus akun. Coba lagi nanti."
                deleting = false
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    LinkAccountView(auth: .preview)
}
