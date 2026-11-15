//
//  TemplatePickerView.swift
//  Lookie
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
    let library: TemplateLibrary
    let generator: any TemplateGenerator
    let auth: AuthStage

    @State private var step: Step = .mode
    @State private var preview: TemplateDesign?
    @State private var askToSignIn = false

    init(router: AppRouter, quests: any QuestSource, library: TemplateLibrary, generator: any TemplateGenerator, auth: AuthStage,
         now: Date = Date()) {
        self.router = router
        self.library = library
        self.generator = generator
        self.auth = auth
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
            .signDialog("Masuk dengan Apple dulu?", isPresented: $askToSignIn) { router.openProfile() }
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
                TemplateChooseView(scale: scale, designs: library.made + menu.designs, quest: quest, onStart: { pick(.template(id: $0.id)) }, onPreview: { preview = $0 }, onCreate: create)
            case .create:
                TemplateMakerView(scale: scale, generator: generator, library: library, onStart: { pick(.template(id: $0.id)) })
            }
            TitleSign(title: title, scale: scale)
                .frame(width: size.width, alignment: .top)
            WoodBackButton(scale: scale, action: back)
                .padding(.leading, 28 * scale)
                .padding(.top, 24 * scale)
        }
    }

    // "Buat Sendiri" needs an account, so a guest is first offered the profile page where Sign in with Apple lives.
    private func create() {
        if auth.isSignedIn { step = .create } else { askToSignIn = true }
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

    private func pick(_ choice: TemplateChoice) {
        router.go(Flow.picked(choice))
    }
}

#Preview(traits: .landscapeLeft) {
    TemplatePickerView(router: AppRouter(route: .templates), quests: DailyQuestSource(),
                       library: TemplateLibrary(repository: LocalTemplateStore()), generator: AppServices.shared.templateGenerator, auth: .preview)
}
