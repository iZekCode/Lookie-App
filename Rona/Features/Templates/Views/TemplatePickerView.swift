//
//  TemplatePickerView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Pick what to paint in two steps: a free canvas or a picture, then which picture (today's star picture is shown first); all are open.
struct TemplatePickerView: View {
    private enum Step { case mode, choose }

    let router: AppRouter
    let menu: TemplateMenu

    @State private var step: Step = .mode
    @State private var selected: TemplateDesign

    init(router: AppRouter, quests: any QuestSource, now: Date = Date()) {
        self.router = router
        let menu = TemplateMenu(date: now, source: quests)
        self.menu = menu
        _selected = State(initialValue: menu.quest ?? menu.designs[0])
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack(alignment: .topLeading) {
                WallBackdrop(size: proxy.size, showsFloor: step == .mode, dim: 0.5)
                switch step {
                case .mode:
                    TemplateModeView(scale: scale, onFree: { pick(.freeCanvas) }, onTemplate: { step = .choose })
                case .choose:
                    TemplateChooseView(scale: scale, designs: menu.designs, selected: $selected) { pick(.template(id: $0.id)) }
                }
                TitleSign(title: step == .mode ? "Pilih Mode" : "Pilih Template", scale: scale)
                    .frame(width: proxy.size.width, alignment: .top)
                WoodBackButton(scale: scale, action: back)
                    .padding(.leading, 28 * scale)
                    .padding(.top, 24 * scale)
            }
        }
        .ignoresSafeArea()
    }

    private func back() {
        switch step {
        case .mode: router.home()
        case .choose: step = .mode
        }
    }

    private func pick(_ choice: TemplateChoice) {
        router.go(Flow.picked(choice))
    }
}

#Preview(traits: .landscapeLeft) {
    TemplatePickerView(router: AppRouter(route: .templates), quests: DailyQuestSource())
}
