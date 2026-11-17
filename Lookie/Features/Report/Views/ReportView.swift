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
                    // The title and the switch stop growing at a big size, so the page below them keeps its room; the page itself keeps growing and scrolls.
                    VStack(spacing: 24 * scale) {
                        header(scale: scale)
                        ReportModeSwitch(selection: stage.mode) { mode in
                            Task { await stage.setMode(mode) }
                        }
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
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

    // The plain cream page of the new design, up to every edge, behind the safe areas too.
    private var background: some View {
        ReportColors.page.ignoresSafeArea()
    }

    private func header(scale: CGFloat) -> some View {
        ZStack {
            Text("Laporan kegiatan")
                .scaledFont(size: 56 * scale, weight: .semibold)
                .foregroundStyle(ReportColors.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 96 * scale)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button(action: router.home) {
                    Image(systemName: "chevron.left")
                        .scaledFont(size: 30 * scale, weight: .semibold)
                        .foregroundStyle(ReportColors.ink)
                        .frame(width: 72 * scale, height: 72 * scale)
                        .background(.white, in: Circle())
                        .overlay(Circle().stroke(ReportColors.line, lineWidth: 1))
                        .shadow(color: .black.opacity(0.08), radius: 4 * scale, y: 2 * scale)
                }
                .buttonStyle(.tapSound)
                .accessibilityLabel("Beranda")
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
