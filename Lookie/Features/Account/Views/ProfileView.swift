//
//  ProfileView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import AuthenticationServices
import SwiftUI

// For the parent: one liquid glass pane over the wall with the child's nickname and whether the paintings are saved to an Apple account, where to sign in, sign out or delete the account. Sizes follow the Figma frame, 1561 points wide.
struct ProfileView: View {
    let auth: AuthStage
    let clock: RoomClock
    let loader: GalleryRoomLoader

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @FocusState private var nameFocused: Bool
    @AccessibilityFocusState private var statusFocused: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1
    @State private var name = ""
    @State private var nonce = ""
    @State private var message: LocalizedStringKey?
    @State private var working: LocalizedStringKey?
    @State private var confirmSignOut = false
    @State private var confirmForceSignOut = false
    @State private var confirmDelete = false

    private static let ink = Color.black
    private static let mutedInk = Color(white: 0.3)
    private static let warning = Color(red: 0.7, green: 0.1, blue: 0.1)

    var body: some View {
        WallBackground(clock: clock, loader: loader) { _ in
            GeometryReader { proxy in
                page(scale: proxy.size.width / 1561, size: proxy.size)
            }
        }
        .glassDialog("Keluar dari akun?", isPresented: $confirmSignOut) { signOut(force: false) }
        .glassDialog("Lukisan belum selesai disimpan. Tetap keluar?", isPresented: $confirmForceSignOut) { signOut(force: true) }
        .glassDialog("Hapus akun dan semua lukisan? Ini tidak bisa dibatalkan.", isPresented: $confirmDelete) { deleteAccount() }
        .immersive()
        .onAppear { name = auth.nickname.value ?? "" }
        .onChange(of: auth.nickname.value) { _, value in
            if !nameFocused { name = value ?? "" }
        }
    }

    private func page(scale: CGFloat, size: CGSize) -> some View {
        let grown = Theme.grown(growth)
        return ZStack(alignment: .topLeading) {
            ViewThatFits(in: .vertical) {
                pane(scale: scale)
                ScrollView { pane(scale: scale) }.scrollIndicators(.hidden)
            }
            .frame(maxWidth: 1000 * scale * grown)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.top, 130 * scale)
            .padding(.bottom, 150 * scale)

            PageTitle(title: "Profil", scale: scale)
                .padding(.top, 24 * scale)
                .frame(width: size.width, alignment: .top)
            GlassIconButton(symbol: "chevron.backward", label: "Kembali") { close() }
                .padding(.leading, 28 * scale)
                .padding(.top, 24 * scale)

            VStack(spacing: 16 * scale) {
                status(scale: scale)
                links(scale: scale)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 24 * scale)
        }
    }

    // MARK: Pane

    private func pane(scale: CGFloat) -> some View {
        VStack(spacing: 24 * scale) {
            nicknameCard(scale: scale)
            if auth.isSignedIn {
                signedInCard(scale: scale)
                deleteButton(scale: scale)
            } else {
                guestCard(scale: scale)
            }
        }
        .padding(40 * scale)
        .frame(maxWidth: .infinity)
        .glassPanel(cornerRadius: 64 * scale)
    }

    private func nicknameCard(scale: CGFloat) -> some View {
        card(scale: scale) {
            HStack(spacing: 28 * scale) {
                tile("person.crop.circle", scale: scale)
                VStack(alignment: .leading, spacing: 2 * scale) {
                    Text("Nama panggilan")
                        .font(Theme.signFont(size: 24 * scale))
                        .foregroundStyle(Self.mutedInk)
                    TextField("", text: $name, prompt: Text("Ketuk untuk mengisi").foregroundStyle(.black.opacity(0.4)))
                        .font(Theme.signFont(size: Theme.FontSize.body * scale))
                        .foregroundStyle(Self.ink)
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
                        .accessibilityLabel("Nama panggilan")
                }
                Image(systemName: "pencil")
                    .scaledFont(size: 30 * scale)
                    .foregroundStyle(Self.mutedInk)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .onTapGesture { nameFocused = true }
        }
    }

    // MARK: Guest

    private func guestCard(scale: CGFloat) -> some View {
        card(scale: scale) {
            VStack(spacing: 28 * scale) {
                accountText(symbol: "ipad", title: "Hanya tersimpan di iPad ini",
                            detail: "Masuk dengan Apple supaya lukisan tetap aman kalau iPad diganti.", scale: scale)
                SignInWithAppleButton(.continue, onRequest: prepare, onCompletion: finish)
                    .signInWithAppleButtonStyle(.black)
                    .frame(maxWidth: 520 * scale * Theme.grown(growth))
                    .frame(height: max(84 * scale, Theme.minTap))
                    .clipShape(Capsule())
                    .disabled(auth.isBusy)
            }
        }
    }

    // MARK: Signed in

    private func signedInCard(scale: CGFloat) -> some View {
        card(scale: scale) {
            VStack(spacing: 28 * scale) {
                accountText(symbol: "checkmark.icloud", title: "Tersimpan di akun Apple",
                            detail: "Kalau kamu keluar, lukisan di iPad ini dihapus. Lukisan di akunmu tetap aman dan muncul lagi saat kamu masuk.",
                            scale: scale)
                GlassButton(title: "Keluar", width: 240 * scale) {
                    guard !auth.isBusy else { return }
                    confirmSignOut = true
                }
            }
        }
    }

    private func deleteButton(scale: CGFloat) -> some View {
        Button { confirmDelete = true } label: {
            Text("Hapus akun")
                .font(Theme.signFont(size: 28 * scale))
                .foregroundStyle(Self.warning)
                .underline()
                .frame(minWidth: 260 * scale, minHeight: Theme.minTap)
                .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
        .disabled(auth.isBusy)
        .accessibilityHint("Menghapus akun dan semua lukisan. Ini tidak bisa dibatalkan.")
    }

    // MARK: Pieces

    private func accountText(symbol: String, title: LocalizedStringKey, detail: LocalizedStringKey, scale: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 28 * scale) {
            tile(symbol, scale: scale)
            VStack(alignment: .leading, spacing: 8 * scale) {
                Text(title)
                    .font(Theme.signFont(size: Theme.FontSize.body * scale))
                    .foregroundStyle(Self.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(Theme.signFont(size: 28 * scale))
                    .foregroundStyle(Self.mutedInk)
                    .lineSpacing(6 * scale)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func card<Content: View>(scale: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 40 * scale, style: .continuous)
        return content()
            .padding(.horizontal, 32 * scale)
            .padding(.vertical, 28 * scale)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.35), in: shape)
            .overlay(shape.stroke(.white.opacity(0.5), lineWidth: 1))
    }

    private func tile(_ symbol: String, scale: CGFloat) -> some View {
        Image(systemName: symbol)
            .scaledFont(size: 40 * scale)
            .foregroundStyle(Self.ink)
            .frame(width: 84 * scale, height: 84 * scale)
            .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 24 * scale, style: .continuous))
            .accessibilityHidden(true)
    }

    @ViewBuilder private func status(scale: CGFloat) -> some View {
        if let line = working ?? message {
            Text(line)
                .font(Theme.signFont(size: 28 * scale))
                .foregroundStyle(working == nil ? Self.warning : Self.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36 * scale)
                .padding(.vertical, 14 * scale)
                .glassSurface(in: Capsule(), reacts: false)
                .accessibilityFocused($statusFocused)
                .onAppear { statusFocused = true }
        }
    }

    private func links(scale: CGFloat) -> some View {
        HStack(spacing: 28 * scale) {
            Button("Kebijakan Privasi") { openURL(LegalLinks.privacyPolicy) }
            Text("·").accessibilityHidden(true)
            Button("Syarat Penggunaan") { openURL(LegalLinks.termsOfUse) }
        }
        .font(Theme.signFont(size: 24 * scale))
        .foregroundStyle(Self.mutedInk)
        .buttonStyle(.tapSound)
        .frame(minHeight: Theme.minTap)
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
            if (error as? ASAuthorizationError)?.code != .canceled { message = "Belum bisa masuk dengan Apple. Coba lagi." }
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let data = credential.identityToken, let token = String(data: data, encoding: .utf8) else {
                message = "Belum bisa masuk dengan Apple. Coba lagi."
                return
            }
            let nonce = nonce
            working = "Sedang masuk…"
            Task {
                do {
                    try await auth.signInWithApple(idToken: token, nonce: nonce)
                } catch {
                    message = "Belum berhasil masuk. Coba lagi nanti."
                }
                working = nil
            }
        }
    }

    // Leaves the account; if the backup cannot finish, asks once more before erasing what is not saved.
    private func signOut(force: Bool) {
        message = nil
        working = "Menyimpan lukisan…"
        Task {
            do {
                try await auth.signOut(force: force)
            } catch AccountError.backupNotFinished {
                confirmForceSignOut = true
            } catch {
                message = "Belum berhasil keluar. Coba lagi nanti."
            }
            working = nil
        }
    }

    // Closes the page at once: sliding it away kept the gallery wall behind the home page until the slide ended, since the wall is let go only when the page is gone.
    private func close() {
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { dismiss() }
    }

    // Deletes the account after the parent confirms; shows a message if the server says no.
    private func deleteAccount() {
        message = nil
        working = "Menghapus akun…"
        Task {
            do {
                try await auth.deleteAccount()
                close()
            } catch {
                message = "Akun belum terhapus. Coba lagi nanti."
            }
            working = nil
        }
    }
}

#Preview(traits: .landscapeLeft) {
    ProfileView(auth: .preview, clock: RoomClock(), loader: AppServices.shared.galleryRoom)
}
