//
//  DayDetailView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The chosen day: its paintings, the movement numbers, hand dominance and the heatmap.
struct DayDetailView: View {
    let stage: ReportStage
    let router: AppRouter

    var body: some View {
        let report = stage.report
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(report.day.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                if !stage.isDayReady {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                } else if report.paintings.isEmpty {
                    ReportCard {
                        VStack(spacing: 8) {
                            Text("🎨").font(.system(size: 56))
                            Text("Belum ada lukisan di hari ini")
                                .font(.system(size: 22, weight: .heavy, design: .rounded))
                                .foregroundStyle(Theme.ink)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                    }
                } else {
                    PaintingStrip(report: report, stage: stage, router: router)
                    if let stats = report.stats {
                        MovementCard(stats: stats)
                        DominanceCard(stats: stats)
                        HeatmapCard(sessions: stage.daySessions)
                            .id(report.day)
                    } else {
                        ReportCard {
                            Text("Belum ada data gerakan. Lukisan hari ini dibuat dengan sentuhan.")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }
}

// The day's paintings as small pictures; tapping one opens it.
private struct PaintingStrip: View {
    let report: DayReport
    let stage: ReportStage
    let router: AppRouter

    var body: some View {
        ReportCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Text("\(report.paintings.count) lukisan")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    if report.questDone {
                        Label("Tantangan selesai", systemImage: "star.fill")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.orange)
                    }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(report.paintings) { painting in
                            Button {
                                router.go(Flow.open(painting.id, from: .report))
                            } label: {
                                StripThumbnail(painting: painting, stage: stage)
                            }
                            .buttonStyle(.tapSound)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

private struct StripThumbnail: View {
    let painting: Painting
    let stage: ReportStage
    @State private var image: CGImage?

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Color.white
                if let image {
                    Image(decorative: image, scale: 1).resizable().scaledToFit()
                }
            }
            .aspectRatio(CGFloat(SessionStats.heatmapColumns) / CGFloat(SessionStats.heatmapRows), contentMode: .fit)
            .frame(width: 180)
            .padding(5)
            .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 5, y: 3)
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .task(id: painting.id) { image = await stage.thumbnail(for: painting.id) }
    }

    private var title: String {
        let design = painting.templateID.flatMap { TemplateCatalog.design(id: $0)?.title }
        let name = design.map { String(localized: String.LocalizationValue($0)) } ?? String(localized: "Bebas")
        return "\(name) · \(painting.paintedAt.formatted(.dateTime.hour().minute()))"
    }
}
