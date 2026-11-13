//
//  TemplatePickerView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Pick what to paint in two steps: a free canvas or a picture, then which picture (today's star picture is shown big, any other one opens a preview first); all are open.
struct TemplatePickerView: View {
    private enum Step { case mode, choose, create }

    let router: AppRouter
    let menu: TemplateMenu
    let quest: TemplateDesign

    @State private var step: Step = .mode
    @State private var preview: TemplateDesign?
    @State private var made: [TemplateDesign] = TemplateMakerRegistry.designs

    init(router: AppRouter, quests: any QuestSource, now: Date = Date()) {
        self.router = router
        let menu = TemplateMenu(date: now, source: quests)
        self.menu = menu
        quest = menu.quest ?? menu.designs[0]
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                page(scale: scale, size: proxy.size)
                    .blur(radius: preview == nil ? 0 : 5.4 * scale)
                if let preview {
                    TemplatePreviewPopup(design: preview, scale: scale, onStart: { pick(.template(id: preview.id)) }, onClose: { self.preview = nil })
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: preview)
        }
        .ignoresSafeArea()
    }

    private func page(scale: CGFloat, size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            WallBackdrop(size: size, showsFloor: step == .mode, dim: 0.5)
            switch step {
            case .mode:
                TemplateModeView(scale: scale, onFree: { pick(.freeCanvas) }, onTemplate: { step = .choose })
            case .choose:
                TemplateChooseView(scale: scale, designs: made + menu.designs, quest: quest, onStart: { pick(.template(id: $0.id)) }, onPreview: { preview = $0 }, onCreate: { step = .create })
            case .create:
                TemplateMakerView(scale: scale, onStart: startMade)
            }
            TitleSign(title: title, scale: scale)
                .frame(width: size.width, alignment: .top)
            WoodBackButton(scale: scale, action: back)
                .padding(.leading, 28 * scale)
                .padding(.top, 24 * scale)
        }
    }

    private func back() {
        switch step {
        case .mode: router.home()
        case .choose: step = .mode
        case .create: step = .choose
        }
    }

    private var title: LocalizedStringKey {
        switch step {
        case .mode: "Pilih Mode"
        case .choose: "Pilih Template"
        case .create: "Buat Sendiri"
        }
    }

    // PROTOTYPE: a picture made with "Buat sendiri" joins the grid and opens on the easel.
    private func startMade(_ design: TemplateDesign) {
        TemplateMakerRegistry.add(design)
        made = TemplateMakerRegistry.designs
        pick(.template(id: design.id))
    }

    private func pick(_ choice: TemplateChoice) {
        router.go(Flow.picked(choice))
    }
}

#Preview(traits: .landscapeLeft) {
    TemplatePickerView(router: AppRouter(route: .templates), quests: DailyQuestSource())
}
