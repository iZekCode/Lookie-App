//
//  ReportView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The report page for a parent or therapist: the numbers of one painting, or of a whole date range.
struct ReportView: View {
    let router: AppRouter
    @State private var stage: ReportStage

    init(router: AppRouter, gallery: any GalleryRepository, stats: any StatsRepository) {
        self.router = router
        _stage = State(initialValue: ReportStage(gallery: gallery, stats: stats))
    }

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            ZStack {
                VStack(spacing: 40 * scale) {
                    header(scale: scale)
                    ReportModeSwitch(selection: stage.mode) { mode in
                        Task { await stage.setMode(mode) }
                    }
                    content
                }
                .padding(.horizontal, 24 * scale)
                .padding(.top, 28 * scale)
            }
            .ignoresSafeArea(.container, edges: .bottom)
            .environment(\.reportScale, scale)
        }
        .background { background }
        .preferredColorScheme(.light)
        .task { await stage.load() }
    }

    // The Figma tree and hills, stretched over the whole screen up to every edge, behind the safe areas too.
    private var background: some View {
        GeometryReader { proxy in
            Image(decorative: "reportBackground")
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottomTrailing)
                .clipped()
        }
        .background(ReportPalette.background)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func header(scale: CGFloat) -> some View {
        HStack {
            Button(action: router.home) {
                Image(decorative: "reportHome")
                    .resizable().scaledToFit()
                    .frame(width: 50 * scale, height: 50 * scale)
                    .frame(width: 94 * scale, height: 94 * scale)
                    .background(ReportPalette.background, in: Circle())
                    .overlay(Circle().stroke(.black, lineWidth: 1))
                    .shadow(color: .black.opacity(0.25), radius: 4 * scale, y: 4 * scale)
            }
            .buttonStyle(.tapSound)
            .accessibilityLabel("Beranda")
            Spacer()
            ReportHeading(title: "Laporan bermain", size: 52)
                .foregroundStyle(.black)
            Spacer()
            Color.clear.frame(width: 94 * scale, height: 94 * scale)
        }
    }

    @ViewBuilder private var content: some View {
        switch stage.phase {
        case .loading:
            ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            VStack(spacing: 20) {
                Text("Laporan belum bisa dibuka")
                    .scaledFont(size: 26, weight: .heavy, design: .rounded)
                    .foregroundStyle(.black)
                BigButton(title: "Coba lagi", symbol: "arrow.clockwise", tint: ReportPalette.green) {
                    Task { await stage.load() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .ready:
            switch stage.mode {
            case .daily: DailyReportView(stage: stage, router: router)
            case .overall: OverallReportView(stage: stage)
            }
        }
    }
}
