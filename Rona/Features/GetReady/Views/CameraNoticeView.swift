//
//  CameraNoticeView.swift
//  Rona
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
                .font(.system(size: 96 * scale, weight: .bold))
                .foregroundStyle(.white.opacity(0.8))
            Text(LocalizedStringKey(mode.title))
                .font(Theme.signFont(size: Theme.FontSize.title * scale))
                .foregroundStyle(.white)
            if !mode.message.isEmpty {
                Text(LocalizedStringKey(mode.message))
                    .font(Theme.signFont(size: Theme.FontSize.body * scale))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: 900 * scale)
            }
            HStack(spacing: 32 * scale) {
                if mode.offersSettings {
                    PaperButton(title: "Pengaturan", scale: scale, action: openSettings)
                }
                PaperButton(title: "Menggambar", scale: scale, action: carryOn)
            }
        }
        .padding(28 * scale)
    }
}

#Preview {
    GeometryReader { proxy in
        ZStack {
            WallBackdrop(size: proxy.size, dim: 0.5)
            CameraNoticeView(mode: .denied, openSettings: {}, carryOn: {})
        }
    }
}
