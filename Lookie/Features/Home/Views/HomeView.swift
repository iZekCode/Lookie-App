//
//  HomeView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import SwiftUI

// The home page: a treehouse with liquid glass buttons to paint, see the report or open the gallery, and one more on top to go on with an unfinished painting; the settings and the profile sit at the top right. Changed settings are only kept after "Simpan", and a tap next to the board puts them back; uses touch, since hands are not tracked here.
struct HomeView: View {
    let router: AppRouter
    let roomLoader: HomeRoomLoader
    @Bindable var clock: RoomClock
    @Bindable var settings: SettingsStore
    var hasDraft = false
    var carryOn: () -> Void = {}
    var dropDraft: () -> Void = {}
    @State private var confirmingNew = false
    @State private var showingSettings = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            GeometryReader { proxy in
                let signWidth = proxy.size.width * 360 / 1561
                let edge = proxy.size.width * 28 / 1561
                ZStack {
                    HomeRoomView(loader: roomLoader, forcedTime: clock.forced)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    VStack(spacing: signWidth * 0.06) {
                        if hasDraft {
                            GlassButton(title: "Lanjutkan", width: signWidth, action: carryOn)
                        }
                        GlassButton(title: hasDraft ? "Mulai Baru" : "Mulai", width: signWidth) {
                            if hasDraft { confirmingNew = true } else { router.go(Flow.paint) }
                        }
                        GlassButton(title: "Galeri", width: signWidth) {
                            router.go(.gallery3D(start: 0, justHung: false))
                        }
                        GlassButton(title: "Laporan", width: signWidth) {
                            router.go(.report)
                        }
                    }
                    .position(x: proxy.size.width * 1236.5 / 1561, y: proxy.size.height * (hasDraft ? 682 : 764) / 1090)

                    HStack(spacing: 16) {
                        cornerButton("gearshape.fill", label: "Pengaturan") { showingSettings = true }
                        cornerButton("person.fill", label: "Profil") { router.openProfile() }
                            .accessibilityHint("Membuka profil dan akun")
                    }
                    .padding(edge)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

                    TimeOfDayPicker(selection: $clock.forced)
                        .padding(edge)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                    if showingSettings {
                        settingsBoard(scale: proxy.size.width / 1561)
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: showingSettings)
            }
            .ignoresSafeArea()
        }
        .glassDialog("Hapus lukisan sebelumnya?", isPresented: $confirmingNew) {
            dropDraft()
            router.go(Flow.paint)
        }
    }

    private func cornerButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(size: 40, weight: .semibold)
                .foregroundStyle(.black)
                .frame(width: Theme.minTap, height: Theme.minTap)
                .glassSurface(in: Circle())
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }

    private func settingsBoard(scale: CGFloat) -> some View {
        SettingsBoard(settings: $settings.values, scale: scale, dismiss: {
            settings.revert()
            showingSettings = false
        }) {
            GlassButton(title: "Simpan", width: 280 * scale) {
                settings.save()
                showingSettings = false
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    HomeView(router: AppRouter(), roomLoader: HomeRoomLoader(), clock: RoomClock(), settings: .temporary())
}
