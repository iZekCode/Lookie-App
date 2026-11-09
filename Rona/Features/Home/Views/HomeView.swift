//
//  HomeView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

// The home page: a treehouse with three wooden signs to paint, see the report or open the gallery; uses touch, since hands are not tracked here.
struct HomeView: View {
    let router: AppRouter
    let auth: AuthStage

    @State private var showAccount = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            GeometryReader { proxy in
                let signWidth = proxy.size.width * 371 / 1561
                ZStack {
                    Image("treehouseScenery")
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    VStack(spacing: 0) {
                        SignButton(title: "Mulai", width: signWidth) {
                            router.go(Flow.paint)
                        }
                        SignButton(title: "Galeri", width: signWidth) {
                            router.go(.gallery3D(start: 0, justHung: false))
                        }
                        SignButton(title: "Laporan", width: signWidth) {
                            router.go(.report)
                        }
                    }
                    .position(x: proxy.size.width * 1236.5 / 1561, y: proxy.size.height * 764 / 1090)
                }
            }
            .ignoresSafeArea()

            Button { showAccount = true } label: {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.55))
                    .frame(width: Theme.minTap, height: Theme.minTap)
            }
            .accessibilityLabel("Akun")
            .padding(20)

            #if DEBUG
            Button { router.go(.performanceGate) } label: {
                Image(systemName: "speedometer")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.35))
                    .frame(width: Theme.minTap, height: Theme.minTap)
            }
            .accessibilityLabel("Uji performa")
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            #endif
        }
        .sheet(isPresented: $showAccount) { LinkAccountView(auth: auth) }
    }
}

#Preview(traits: .landscapeLeft) {
    HomeView(router: AppRouter(), auth: .preview)
}
