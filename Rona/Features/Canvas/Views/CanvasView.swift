//
//  CanvasView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The painting page: the canvas fills the window, and a finger or Pencil paints with the left character.
struct CanvasView: View {
    let router: AppRouter
    @State private var playground: Playground

    init(router: AppRouter, templateID: String?) {
        self.router = router
        _playground = State(initialValue: Playground(templateID: templateID))
    }

    var body: some View {
        ZStack {
            CanvasSceneView(playground: playground)
                .ignoresSafeArea()
                .pointerInput(playground.pointer)
            VStack {
                HStack {
                    RoundButton(symbol: "house.fill", tint: .green, action: router.home)
                    Spacer()
                }
                Spacer()
            }
            .padding(20)
        }
        .onAppear { playground.start() }
        .onDisappear { playground.stop() }
    }
}

#Preview(traits: .landscapeLeft) {
    CanvasView(router: AppRouter(route: .canvas(templateID: nil)), templateID: nil)
}
