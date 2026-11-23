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
    let clock: RoomClock
    let loader: GalleryRoomLoader

    @State private var step: Step = .mode
    @State private var makerStage: TemplateMakerView.Stage = .source
    @State private var preview: TemplateDesign?
    @State private var askToSignIn = false
    @State private var askToDelete = false

    init(router: AppRouter, quests: any QuestSource, library: TemplateLibrary, generator: any TemplateGenerator, auth: AuthStage,
         clock: RoomClock, loader: GalleryRoomLoader, now: Date = Date()) {
        self.router = router
        self.library = library
        self.generator = generator
        self.auth = auth
        self.clock = clock
        self.loader = loader
        let menu = TemplateMenu(date: now, source: quests)
        self.menu = menu
        quest = menu.quest ?? menu.designs[0]
    }

    var body: some View {
        WallBackground(clock: clock, loader: loader) { stage in
            GeometryReader { proxy in
                let scale = proxy.size.width / 1561
                ZStack {
                    page(stage: stage, scale: scale, size: proxy.size)
                        .opacity(preview == nil ? 1 : 0)
                        .allowsHitTesting(preview == nil)
                    if let preview {
                        TemplatePreviewPopup(stage: stage, design: preview, scale: scale,
                                             onDelete: preview.id.hasPrefix(CustomTemplate.templateIDPrefix) ? { askToDelete = true } : nil,
                                             onStart: { pick(.template(id: preview.id)) }, onClose: { self.preview = nil })
                            .transition(.opacity)
                    }
                }
                .animation(.easeOut(duration: 0.12), value: preview)
            }
        }
        .glassDialog("Masuk dengan Apple dulu?", isPresented: $askToSignIn) { router.openProfile() }
        .glassDialog("Hapus gambar ini?", isPresented: $askToDelete, onConfirm: deletePreview)
    }

    private func deletePreview() {
        guard let design = preview else { return }
        preview = nil
        Task { await library.remove(id: design.id) }
    }

    private func page(stage: WallStage, scale: CGFloat, size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            switch step {
            case .mode:
                TemplateModeView(stage: stage, onFree: { pick(.freeCanvas) }, onTemplate: { step = .choose })
            case .choose:
                TemplateChooseView(stage: stage, made: library.made, designs: menu.designs, quest: quest, onStart: { pick(.template(id: $0.id)) }, onPreview: { preview = $0 }, onCreate: create)
            case .create:
                TemplateMakerView(wall: stage, scale: scale, generator: generator, library: library, onStart: { pick(.template(id: $0.id)) }, stage: $makerStage)
            }
            PageTitle(title: title, scale: scale)
                .padding(.top, 24 * scale)
                .frame(width: size.width, alignment: .top)
            GlassIconButton(symbol: step == .mode ? "house.fill" : "chevron.backward", label: step == .mode ? "Home" : "Kembali", action: back)
                .padding(.leading, 28 * scale)
                .padding(.top, 24 * scale)
        }
    }

    private func create() {
        if auth.isSignedIn { step = .create } else { askToSignIn = true }
    }

    private func back() {
        switch step {
        case .mode: router.home()
        case .choose: step = .mode
        case .create:
            if makerStage == .source { step = .choose } else { makerStage = .source }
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
                       library: TemplateLibrary(repository: LocalTemplateStore()), generator: AppServices.shared.templateGenerator, auth: .preview,
                       clock: RoomClock(), loader: AppServices.shared.galleryRoom)
}
