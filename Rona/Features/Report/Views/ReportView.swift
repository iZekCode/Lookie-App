//
//  ReportView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The report page for a parent or therapist: a month calendar on the left, and on the right the movement numbers of the chosen day.
struct ReportView: View {
    let router: AppRouter
    @State private var stage: ReportStage

    init(router: AppRouter, gallery: any GalleryRepository, stats: any StatsRepository) {
        self.router = router
        _stage = State(initialValue: ReportStage(gallery: gallery, stats: stats))
    }

    var body: some View {
        ZStack {
            PageBackground()
            VStack(spacing: 16) {
                HStack {
                    RoundIconButton(symbol: "house.fill", label: "Beranda", tint: Theme.report, action: router.home)
                    Spacer()
                    Text("Laporan")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.titleGradient)
                    Spacer()
                    Color.clear.frame(width: 64, height: 64)
                }
                content
            }
            .padding(24)
        }
        .task { await stage.load() }
        .task(id: stage.selected) { await stage.loadSelectedDay() }
    }

    @ViewBuilder private var content: some View {
        switch stage.phase {
        case .loading:
            ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            VStack(spacing: 20) {
                Text("Laporan belum bisa dibuka")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                BigButton(title: "Coba lagi", symbol: "arrow.clockwise", tint: Theme.report) {
                    Task { await stage.load() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .ready:
            HStack(alignment: .top, spacing: 24) {
                MonthCalendarCard(stage: stage)
                    .frame(maxWidth: .infinity)
                DayDetailView(stage: stage, router: router)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// A round icon button, big enough for a finger.
struct RoundIconButton: View {
    let symbol: String
    let label: LocalizedStringKey
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(tint.gradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: tint.opacity(0.35), radius: 6, y: 3)
        }
        .buttonStyle(.tapSound)
        .accessibilityLabel(label)
    }
}

// The white rounded panel the report's blocks sit on.
struct ReportCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
    }
}
