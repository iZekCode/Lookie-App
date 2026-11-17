//
//  ProfileView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import AuthenticationServices
import SwiftUI

// For the parent: the child's nickname, whether the paintings are saved to an Apple account, and sign in, sign out or delete the account. Sizes follow the Figma frame, 1561 points wide.
struct ProfileView: View {
    let auth: AuthStage

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @FocusState private var nameFocused: Bool
    @AccessibilityFocusState private var statusFocused: Bool
    @State private var name = ""
    @State private var nonce = ""
    @State private var message: LocalizedStringKey?
    @State private var working: LocalizedStringKey?
    @State private var confirmSignOut = false
    @State private var confirmForceSignOut = false
    @State private var confirmDelete = false

    private static let frame = CGSize(width: 1561, height: 1090)
    private static let stripTop: CGFloat = 262
    private static let stripHeight: CGFloat = 92
    private static let stripGap: CGFloat = 14

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / Self.frame.width
            ZStack(alignment: .topLeading) {
                WallBackdrop(size: proxy.size, dim: 0.5)
                    .blur(radius: 5.4)
                content(scale: scale)
                    .offset(y: (proxy.size.height - Self.frame.height * scale) / 2)
                WoodBackButton(scale: scale) { dismiss() }
                    .padding(.leading, 28 * scale)
                    .padding(.top, 24 * scale)
            }
            .glassDialog("Keluar dari akun?", isPresented: $confirmSignOut) { signOut(force: false) }
            .glassDialog("Belum tersimpan. Tetap keluar?", isPresented: $confirmForceSignOut) { signOut(force: true) }
            .glassDialog("Hapus akun dan semua lukisan?", isPresented: $confirmDelete) { deleteAccount() }
        }
        .ignoresSafeArea()
        .immersive()
        .onAppear { name = auth.nickname.value ?? "" }
        .onChange(of: auth.nickname.value) { _, value in
            if !nameFocused { name = value ?? "" }
        }
    }

    private func content(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image(decorative: "boardWood")
                .resizable()
                .frame(width: 1056.8 * scale, height: 699.4 * scale)
                .shadow(color: .black.opacity(0.35), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
                .offset(x: 252 * scale, y: 195 * scale)

            row(0, symbol: "person.crop.circle", scale: scale) { nicknameField(scale: scale) }
            if auth.isSignedIn {
                signedInRows(scale: scale)
            } else {
                guestRows(scale: scale)
            }

            if let line = working ?? message {
                Text(line)
                    .font(Theme.signFont(size: Theme.FontSize.label * scale))
                    .foregroundStyle(working == nil ? Color(red: 1, green: 0.75, blue: 0.7) : .white)
                    .multilineTextAlignment(.center)
                    .frame(width: 720 * scale)
                    .offset(x: 420.5 * scale, y: 840 * scale)
                    .accessibilityFocused($statusFocused)
                    .onAppear { statusFocused = true }
            }

            TitleSign(title: "Profil", scale: scale)
                .offset(x: 530.5 * scale)

            links(scale: scale)
        }
        .frame(width: Self.frame.width * scale, height: Self.frame.height * scale, alignment: .topLeading)
    }

    // MARK: Guest

    @ViewBuilder private func guestRows(scale: CGFloat) -> some View {
        row(1, symbol: "ipad", scale: scale) {
            Text("Lukisan hanya ada di iPad ini. Masuk dengan Apple supaya tidak hilang kalau iPad diganti.")
        }
        SignInWithAppleButton(.continue, onRequest: prepare, onCompletion: finish)
            .signInWithAppleButtonStyle(.white)
            .frame(width: 520 * scale, height: 84 * scale)
            .clipShape(RoundedRectangle(cornerRadius: 18 * scale))
            .shadow(color: .black.opacity(0.3), radius: 3 * scale, x: 5 * scale, y: 5 * scale)
            .disabled(auth.isBusy)
            .offset(x: 520.5 * scale, y: 540 * scale)
    }

    // MARK: Signed in

    @ViewBuilder private func signedInRows(scale: CGFloat) -> some View {
        row(1, symbol: "checkmark.icloud", scale: scale) { Text("Tersimpan di akun Apple.") }
        row(2, symbol: "info.circle", scale: scale) {
            Text("Keluar menghapus lukisan di iPad ini. Lukisan tetap tersimpan di akunmu.")
        }
        SignButton(title: "Keluar", width: 400 * scale, bold: true) {
            guard !auth.isBusy else { return }
            confirmSignOut = true
        }
        .shadow(color: .black.opacity(0.3), radius: 3 * scale, x: 5 * scale, y: 5 * scale)
        .offset(x: 580.5 * scale, y: 580 * scale)
        Button { confirmDelete = true } label: {
            Text("Hapus akun")
                .font(Theme.signFont(size: Theme.FontSize.label * scale))
                .foregroundStyle(Color(red: 1, green: 0.75, blue: 0.7))
                .frame(width: 260 * scale, height: Theme.minTap)
                .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .disabled(auth.isBusy)
        .accessibilityHint("Menghapus akun dan semua lukisan. Ini tidak bisa dibatalkan.")
        .offset(x: 650.5 * scale, y: 755 * scale)
    }

    // MARK: Pieces

    private func row<Content: View>(_ index: Int, symbol: String, scale: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        let top = Self.stripTop + CGFloat(index) * (Self.stripHeight + Self.stripGap)
        return ZStack(alignment: .leading) {
            Image(decorative: "boardRow").resizable().frame(width: 888 * scale, height: Self.stripHeight * scale)
            HStack(spacing: 36 * scale) {
                Image(systemName: symbol)
                    .scaledFont(size: 38 * scale, weight: .regular)
                    .foregroundStyle(.white)
                    .frame(width: 50 * scale)
                    .accessibilityHidden(true)
                content()
                    .font(Theme.signFont(size: Theme.FontSize.label * scale))
                    .foregroundStyle(.white)
                    .lineSpacing(10 * scale)
                    .minimumScaleFactor(0.4)
                    .frame(width: 720 * scale, height: (Self.stripHeight - 20) * scale, alignment: .leading)
            }
            .padding(.leading, 38 * scale)
        }
        .frame(width: 888 * scale, height: Self.stripHeight * scale, alignment: .leading)
        .offset(x: 337 * scale, y: top * scale)
    }

    private func nicknameField(scale: CGFloat) -> some View {
        HStack(spacing: 12 * scale) {
            TextField("Nama panggilan", text: $name, prompt: Text("Nama panggilan").foregroundStyle(.white.opacity(0.55)))
                .focused($nameFocused)
                .submitLabel(.done)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .onSubmit { saveName() }
                .onChange(of: name) { _, value in
                    if value.count > Nickname.maxLength { name = String(value.prefix(Nickname.maxLength)) }
                }
                .onChange(of: nameFocused) { _, focused in
                    if !focused { saveName() }
                }
            Image(systemName: "pencil")
                .foregroundStyle(.white.opacity(0.6))
                .accessibilityHidden(true)
        }
    }

    private func links(scale: CGFloat) -> some View {
        HStack(spacing: 28 * scale) {
            Button("Kebijakan Privasi") { openURL(LegalLinks.privacyPolicy) }
            Text("·").accessibilityHidden(true)
            Button("Syarat Penggunaan") { openURL(LegalLinks.termsOfUse) }
        }
        .font(Theme.signFont(size: Theme.FontSize.label * scale))
        .foregroundStyle(Theme.sunlight)
        .buttonStyle(.tapSound)
        .frame(width: Self.frame.width * scale, height: Theme.minTap)
        .offset(y: 940 * scale)
    }

    // MARK: Actions

    private func saveName() {
        let typed = name
        name = Nickname.clean(typed) ?? ""
        Task { await auth.setNickname(typed) }
    }

    private func prepare(_ request: ASAuthorizationAppleIDRequest) {
        message = nil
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
            working = "Masuk..."
            Task {
                do {
                    try await auth.signInWithApple(idToken: token, nonce: nonce)
                } catch {
                    message = "Gagal masuk. Coba lagi nanti."
                }
                working = nil
            }
        }
    }

    // Leaves the account; if the backup cannot finish, asks once more before erasing what is not saved.
    private func signOut(force: Bool) {
        message = nil
        working = "Menyimpan lukisan..."
        Task {
            do {
                try await auth.signOut(force: force)
            } catch AccountError.backupNotFinished {
                confirmForceSignOut = true
            } catch {
                message = "Gagal keluar. Coba lagi nanti."
            }
            working = nil
        }
    }

    // Deletes the account after the parent confirms; shows a message if the server says no.
    private func deleteAccount() {
        message = nil
        working = "Menghapus akun..."
        Task {
            do {
                try await auth.deleteAccount()
                dismiss()
            } catch {
                message = "Gagal menghapus akun. Coba lagi nanti."
            }
            working = nil
        }
    }
}

#Preview(traits: .landscapeLeft) {
    ProfileView(auth: .preview)
}
