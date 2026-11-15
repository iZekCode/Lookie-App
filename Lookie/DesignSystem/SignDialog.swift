//
//  SignDialog.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// A wooden board that asks a yes or no question: a short title, "Batal" on cream paper and "Ya" on dark wood.
struct SignDialog: View {
    let title: LocalizedStringKey
    let confirm: () -> Void
    let cancel: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    private static let boardSize = CGSize(width: 726.143, height: 226)
    private static let buttonSize = CGSize(width: 221, height: 84.447)
    private static let buttonImage = CGSize(width: 230, height: 93.447)

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                Color.black.opacity(0.6)
                    .contentShape(Rectangle())
                    .onTapGesture {}
                board(scale: scale * Theme.grown(growth), fontScale: scale)
            }
        }
        .ignoresSafeArea()
    }

    private func board(scale: CGFloat, fontScale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("dialogBoard")
                .resizable()
                .scaleEffect(x: -1, y: 1)
                .frame(width: Self.boardSize.width * scale, height: Self.boardSize.height * scale)
                .shadow(color: .black.opacity(0.35), radius: 14.9 * scale, x: 10 * scale, y: 10 * scale)
            Text(title)
                .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 521 * scale, height: 64 * scale)
                .offset(x: 102 * scale, y: 61 * scale)
            HStack(spacing: 48 * scale) {
                button("Batal", image: "dialogCancel", ink: Theme.signInk, scale: scale, fontScale: fontScale, action: cancel)
                button("Ya", image: "dialogConfirm", ink: .white, scale: scale, fontScale: fontScale, action: confirm)
            }
            .offset(x: 117.5 * scale, y: 161 * scale)
        }
        .frame(width: Self.boardSize.width * scale, height: Self.boardSize.height * scale, alignment: .topLeading)
    }

    private func button(_ title: LocalizedStringKey, image: String, ink: Color, scale: CGFloat, fontScale: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                Image(image)
                    .resizable()
                    .frame(width: Self.buttonImage.width * scale, height: Self.buttonImage.height * scale)
                    .shadow(color: .black.opacity(0.25), radius: 4 * scale, x: 5 * scale, y: 5 * scale)
                Text(title)
                    .font(Theme.signFont(size: Theme.FontSize.title * fontScale))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: Self.buttonSize.width * scale, height: 64 * scale)
                    .offset(y: 10 * scale)
            }
            .frame(width: Self.buttonSize.width * scale, height: Self.buttonSize.height * scale, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.tapSound)
    }
}

extension View {
    // Shows the wooden yes or no board over the page while `isPresented` is on; "Ya" runs `onConfirm`, "Batal" only closes it.
    func signDialog(_ title: LocalizedStringKey, isPresented: Binding<Bool>, onConfirm: @escaping () -> Void) -> some View {
        overlay {
            if isPresented.wrappedValue {
                SignDialog(title: title, confirm: {
                    isPresented.wrappedValue = false
                    onConfirm()
                }, cancel: {
                    isPresented.wrappedValue = false
                })
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isPresented.wrappedValue)
    }
}

#Preview(traits: .landscapeLeft) {
    Color.cyan.opacity(0.3)
        .ignoresSafeArea()
        .signDialog("Keluar tanpa menyimpan?", isPresented: .constant(true)) {}
}
