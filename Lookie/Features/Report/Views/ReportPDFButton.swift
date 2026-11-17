//
//  ReportPDFButton.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// One report the button can make at once, as it is named in the list of choices.
struct ReportPDFChoice {
    let title: LocalizedStringKey
    let make: @MainActor () async -> URL?
}

// The paintings a parent can tick to put in one PDF: what to show for each, and how to make the file of the ticked ones.
struct ReportPDFPicker {
    let paintings: [Painting]
    let calendar: Calendar
    let thumbnail: @MainActor (Painting.ID) async -> CGImage?
    let make: @MainActor (Set<Painting.ID>) async -> URL?
}

// The button that downloads a report as a PDF and opens the share sheet for it; it sits beside the date button. With one choice and nothing to pick it makes that report at once, otherwise a glass dialog first asks which report, or which paintings.
struct ReportPDFButton: View {
    @Environment(\.reportScale) private var scale
    let choices: [ReportPDFChoice]
    var picker: ReportPDFPicker?
    @State private var busy = false
    @State private var asking = false
    @State private var file: ReportPDFFile?
    @State private var failed = false

    var body: some View {
        Button {
            if choices.count == 1, picker == nil, let only = choices.first { start(only.make) } else { setAsking(true) }
        } label: {
            HStack(spacing: 14 * scale) {
                ZStack {
                    if busy {
                        ProgressView().tint(ReportColors.blueText).accessibilityHidden(true)
                    } else {
                        Image(systemName: "square.and.arrow.down")
                            .scaledFont(size: 30 * scale, weight: .regular)
                    }
                }
                .frame(minWidth: 34 * scale, minHeight: 34 * scale)
                Text("Unduh laporan")
                    .scaledFont(size: 30 * scale, weight: .semibold)
                    .wrapsAtLargeText()
            }
            .foregroundStyle(ReportColors.blueText)
            .padding(.horizontal, 26 * scale)
            .frame(minHeight: 72 * scale)
            .background(ReportColors.blueButton, in: Capsule())
            .overlay(Capsule().stroke(ReportColors.blueEdge, lineWidth: 1))
        }
        .buttonStyle(.tapSound)
        .disabled(busy)
        .accessibilityValue(busy ? "Sedang dibuat" : "")
        .accessibilityHint("Membuat berkas PDF yang bisa dibagikan")
        .fullScreenCover(isPresented: $asking) {
            ReportPDFDialog(choices: choices, picker: picker) { choice in
                setAsking(false)
                start(choice.make)
            } onPick: { ids in
                setAsking(false)
                if let picker { start { await picker.make(ids) } }
            } onCancel: {
                setAsking(false)
            }
            .presentationBackground(.clear)
        }
        .sheet(item: $file) { file in
            ReportShareSheet(url: file.url).ignoresSafeArea()
        }
        .alert("PDF belum bisa dibuat", isPresented: $failed) {
            Button("Mengerti", role: .cancel) {}
        }
    }

    // The dialog comes and goes without the cover sliding, so it feels like the page's other glass questions.
    private func setAsking(_ value: Bool) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { asking = value }
    }

    private func start(_ make: @escaping @MainActor () async -> URL?) {
        Task {
            busy = true
            await Task.yield()
            let url = await make()
            busy = false
            if let url { file = ReportPDFFile(url: url) } else { failed = true }
        }
    }
}
