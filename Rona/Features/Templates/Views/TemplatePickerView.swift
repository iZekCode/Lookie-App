//
//  TemplatePickerView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Pick what to paint: today's star picture first, a free canvas, then every picture by level; all are open.
struct TemplatePickerView: View {
    let router: AppRouter
    let menu: TemplateMenu

    init(router: AppRouter, quests: any QuestSource, now: Date = Date()) {
        self.router = router
        menu = TemplateMenu(date: now, source: quests)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            PageBackground()
            ScrollView {
                VStack(spacing: 36) {
                    Text("Mau melukis apa?")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.titleGradient)
                        .shadow(color: .white, radius: 0, x: 0, y: 3)
                    top
                    ForEach(menu.levels) { level in
                        levelRow(level)
                    }
                }
                .padding(.horizontal, 40)
                .padding(.top, 24)
                .padding(.bottom, 60)
                .frame(maxWidth: .infinity)
            }
            homeButton.padding(20)
        }
    }

    private var top: some View {
        HStack(spacing: 40) {
            if let quest = menu.quest {
                TemplateCard(title: quest.title, style: .quest, design: quest) { pick(.template(id: quest.id)) }
            }
            TemplateCard(title: "Kanvas bebas", style: .free) { pick(.freeCanvas) }
        }
        .padding(.top, 12)
    }

    private func levelRow(_ level: TemplateMenu.Level) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 6) {
                ForEach(0..<level.number, id: \.self) { _ in
                    Image(systemName: "circle.fill").font(.system(size: 18)).foregroundStyle(Theme.ink.opacity(0.5))
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Tingkat \(level.number)")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 24, alignment: .leading)], alignment: .leading, spacing: 24) {
                ForEach(level.designs) { design in
                    TemplateCard(title: design.title, style: .tile, design: design) { pick(.template(id: design.id)) }
                }
            }
        }
        .frame(maxWidth: 1000, alignment: .leading)
    }

    private var homeButton: some View {
        Button(action: router.home) {
            Image(systemName: "house.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: Theme.minTap, height: Theme.minTap)
                .background(Theme.report.gradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: Theme.report.opacity(0.4), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Beranda")
    }

    private func pick(_ choice: TemplateChoice) {
        router.go(Flow.picked(choice))
    }
}

#Preview(traits: .landscapeLeft) {
    TemplatePickerView(router: AppRouter(route: .templates), quests: DailyQuestSource())
}
