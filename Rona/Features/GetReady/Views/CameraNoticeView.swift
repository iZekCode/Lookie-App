//
//  CameraNoticeView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// A calm note for when the camera is off or missing; the child can always carry on with a finger.
struct CameraNoticeView: View {
    let mode: GetReadyMode
    let openSettings: () -> Void
    let carryOn: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: mode.symbol)
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(Theme.ink.opacity(0.55))
            Text(mode.title)
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
            if !mode.message.isEmpty {
                Text(mode.message)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.ink.opacity(0.7))
                    .frame(maxWidth: 620)
            }
            if mode.offersSettings {
                Button(action: openSettings) {
                    Label("Buka Pengaturan", systemImage: "gearshape.fill")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 28)
                        .frame(minHeight: Theme.minTap)
                        .background(.white.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            BigButton(title: "Menggambar", symbol: "paintbrush.pointed.fill", tint: Theme.paint, action: carryOn)
        }
        .padding(28)
    }
}

#Preview {
    ZStack {
        PageBackground()
        CameraNoticeView(mode: .denied, openSettings: {}, carryOn: {})
    }
}
