//
//  CameraNoticeView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// A calm note for when the camera is off or missing; the child can always carry on with a finger. `scale` turns Figma points into screen points.
struct CameraNoticeView: View {
    let mode: GetReadyMode
    var scale: CGFloat = 1
    let openSettings: () -> Void
    let carryOn: () -> Void

    var body: some View {
        VStack(spacing: 28 * scale) {
            Image(systemName: mode.symbol)
                .scaledFont(size: 96 * scale, weight: .bold)
                .foregroundStyle(.black)
                .accessibilityHidden(true)
            Text(LocalizedStringKey(mode.title))
                .font(Theme.signFont(size: Theme.FontSize.title * scale))
                .foregroundStyle(.black)
                .boldened(.black, by: 1.2 * scale)
                .accessibilityAddTraits(.isHeader)
            if !mode.message.isEmpty {
                Text(LocalizedStringKey(mode.message))
                    .font(Theme.signFont(size: Theme.FontSize.body * scale))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.black)
                    .frame(maxWidth: 900 * scale)
            }
            HStack(spacing: 32 * scale) {
                if mode.offersSettings {
                    GlassButton(title: "Pengaturan", width: 280 * scale, action: openSettings)
                }
                GlassButton(title: "Menggambar", width: 280 * scale, action: carryOn)
            }
        }
        .padding(48 * scale)
        .glassPanel(cornerRadius: 52 * scale)
        .padding(28 * scale)
        .accessibilityElement(children: .contain)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }
}

#Preview {
    ZStack {
        Color.cyan.opacity(0.4)
        CameraNoticeView(mode: .denied, openSettings: {}, carryOn: {})
    }
}
