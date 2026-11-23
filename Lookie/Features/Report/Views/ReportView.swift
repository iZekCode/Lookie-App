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
                VStack(spacing: 24 * scale) {
                    VStack(spacing: 24 * scale) {
                        header(scale: scale)
                        ReportModeSwitch(selection: stage.mode) { mode in
                            Task { await stage.setMode(mode) }
                        }
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    content
                }
                .padding(.horizontal, 64 * scale)
                .padding(.top, 28 * scale)
            }
            .ignoresSafeArea(.container, edges: .bottom)
            .environment(\.reportScale, scale)
        }
        .background { background }
        .preferredColorScheme(.light)
        .task { await stage.load() }
    }

    private var background: some View {
        (stage.mode == .daily ? ReportColors.page : ReportColors.pageOverall).ignoresSafeArea()
    }

    private func header(scale: CGFloat) -> some View {
        ZStack {
            Text(stage.mode == .daily ? "Laporan Bermain" : "Laporan Kegiatan")
                .scaledFont(size: 52 * scale, weight: .bold)
                .foregroundStyle(ReportColors.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, Theme.minTap + 12 * scale)
                .accessibilityAddTraits(.isHeader)
            HStack {
                GlassIconButton(symbol: "house.fill", label: "Home", action: router.home)
                    .padding(.leading, -36 * scale)
                    .offset(y: -4 * scale)
                Spacer()
            }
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
                BigButton(title: "Coba lagi", symbol: "arrow.clockwise", tint: ReportColors.blue) {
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
