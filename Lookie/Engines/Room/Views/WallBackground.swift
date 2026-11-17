//
//  WallBackground.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// The gallery's empty baked wall behind a page, lit for the time of day; the page draws on top of it with the stage, which says where each frame is. Black until the rooms are ready (they load at launch).
struct WallBackground<Content: View>: View {
    let clock: RoomClock
    let loader: GalleryRoomLoader
    @ViewBuilder let content: (WallStage) -> Content

    @State private var room: GalleryRoom?
    @State private var stage: WallStage?

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.black
                if let stage {
                    GalleryRoomSceneView(room: stage.room)
                    content(stage)
                    ticker(stage)
                }
            }
            .onChange(of: room != nil, initial: true) { _, _ in makeStage(size: proxy.size) }
            .onChange(of: proxy.size) { _, size in stage?.setViewSize(size) }
        }
        .ignoresSafeArea()
        .task { room = await loader.ready() }
        .task(id: "\(stage == nil)-\(clock.forced?.rawValue ?? "")") { await followClock() }
    }

    private func makeStage(size: CGSize) {
        guard stage == nil, let room else { return }
        // The room is shared with the gallery and the other pages, so it starts from the empty first room; a page that hangs frames does so after this.
        room.showFirstRoom()
        let made = WallStage(room: room)
        made.setViewSize(size)
        stage = made
    }

    // Keeps the scroll going on every screen frame while the wall is still moving, and sleeps otherwise.
    private func ticker(_ stage: WallStage) -> some View {
        TimelineView(.animation(paused: !stage.needsTick)) { context in
            Color.clear.onChange(of: context.date) { _, date in stage.tick(date) }
        }
        .allowsHitTesting(false)
    }

    // Checks the clock now and then, so a page left open turns from afternoon to evening by itself.
    private func followClock() async {
        guard let stage else { return }
        while !Task.isCancelled {
            await stage.room.show(clock.time, animated: true)
            try? await Task.sleep(for: .seconds(60))
        }
    }
}
