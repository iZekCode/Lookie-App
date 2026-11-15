//
//  HomeView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

// The home page: a treehouse with three liquid glass buttons to paint, see the report or open the gallery; uses touch, since hands are not tracked here.
struct HomeView: View {
    let router: AppRouter
    let roomLoader: HomeRoomLoader

    #if DEBUG
    @State private var forcedTime: TimeOfDay?
    #endif

    private var shownTime: TimeOfDay? {
        #if DEBUG
        forcedTime
        #else
        nil
        #endif
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            GeometryReader { proxy in
                let signWidth = proxy.size.width * 371 / 1561
                ZStack {
                    HomeRoomView(loader: roomLoader, forcedTime: shownTime)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    VStack(spacing: signWidth * 0.06) {
                        GlassButton(title: "Mulai", width: signWidth) {
                            router.go(Flow.paint)
                        }
                        GlassButton(title: "Galeri", width: signWidth) {
                            router.go(.gallery3D(start: 0, justHung: false))
                        }
                        GlassButton(title: "Laporan", width: signWidth) {
                            router.go(.report)
                        }
                    }
                    .position(x: proxy.size.width * 1236.5 / 1561, y: proxy.size.height * 764 / 1090)

                    Button { router.openProfile() } label: {
                        Image(systemName: "person.fill")
                            .scaledFont(size: 40, weight: .semibold)
                            .foregroundStyle(.black)
                            .frame(width: Theme.minTap, height: Theme.minTap)
                            .glassSurface(in: Circle())
                    }
                    .buttonStyle(.tapSound)
                    .accessibilityLabel("Profil")
                    .padding(48)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            .ignoresSafeArea()

            #if DEBUG
            HStack(spacing: 0) {
                Button { router.go(.performanceGate) } label: {
                    Image(systemName: "speedometer")
                        .scaledFont(size: 28, weight: .semibold)
                        .foregroundStyle(Theme.ink.opacity(0.35))
                        .frame(width: Theme.minTap, height: Theme.minTap)
                }
                .accessibilityLabel("Uji performa")
                TimeOfDayPicker(selection: $forcedTime)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            #endif
        }
    }
}

#Preview(traits: .landscapeLeft) {
    HomeView(router: AppRouter(), roomLoader: HomeRoomLoader())
}
