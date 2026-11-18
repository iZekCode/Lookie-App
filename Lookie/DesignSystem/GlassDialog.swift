//
//  GlassDialog.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// A glass panel over a dimmed page that asks a yes or no question: a short title, "Batal" and "Ya"; a tap on the dimmed page outside the panel is "Batal".
struct GlassDialog: View {
    let title: LocalizedStringKey
    let confirm: () -> Void
    let cancel: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                Color.black.opacity(0.5)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: cancel)
                VStack(spacing: 40 * scale * Theme.grown(growth)) {
                    Text(title)
                        .font(Theme.signFont(size: Theme.FontSize.title * scale))
                        .foregroundStyle(.black)
                        .boldened(.black, by: 1.2 * scale)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 40 * scale) {
                        GlassButton(title: "Batal", width: 240 * scale, action: cancel)
                        GlassButton(title: "Ya", width: 240 * scale, action: confirm)
                    }
                }
                .padding(.horizontal, 64 * scale * Theme.grown(growth))
                .padding(.vertical, 52 * scale * Theme.grown(growth))
                .frame(maxWidth: 900 * scale * Theme.grown(growth))
                .glassPanel(cornerRadius: 52 * scale)
                .contentShape(RoundedRectangle(cornerRadius: 52 * scale, style: .continuous))
                .onTapGesture {}
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, cancel)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }
}

extension View {
    // Shows the glass yes or no question over the page while `isPresented` is on; "Ya" runs `onConfirm`, "Batal" only closes it.
    func glassDialog(_ title: LocalizedStringKey, isPresented: Binding<Bool>, onConfirm: @escaping () -> Void) -> some View {
        overlay {
            if isPresented.wrappedValue {
                GlassDialog(title: title, confirm: {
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
    Color.cyan.opacity(0.6)
        .ignoresSafeArea()
        .glassDialog("Keluar tanpa menyimpan?", isPresented: .constant(true)) {}
}
