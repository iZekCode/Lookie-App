//
//  WallBackground.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// The gallery's empty baked wall behind a page, lit for the time of day; the page draws on top of it with the stage, which says where each frame is. The wall itself is drawn by the app's room view under the page (black until the rooms are ready; they load at launch).
struct WallBackground<Content: View>: View {
    let clock: RoomClock
    let loader: GalleryRoomLoader
    @ViewBuilder let content: (WallStage) -> Content

    @State private var room: GalleryRoom?
    @State private var stage: WallStage?

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.clear
                if let stage {
                    RealityRoomView(room: stage.room)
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
        room.showFirstRoom()
        let made = WallStage(room: room)
        made.setViewSize(size)
        stage = made
    }

    private func ticker(_ stage: WallStage) -> some View {
        TimelineView(.animation(paused: !stage.needsTick)) { context in
            Color.clear.onChange(of: context.date) { _, date in stage.tick(date) }
        }
        .allowsHitTesting(false)
    }

    private func followClock() async {
        guard let stage else { return }
        while !Task.isCancelled {
            await stage.room.show(clock.time, animated: true)
            try? await Task.sleep(for: .seconds(60))
        }
    }
}
