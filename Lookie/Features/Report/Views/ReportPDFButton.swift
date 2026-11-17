//
//  ReportPDFButton.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI

// One report the button can make, as it is named in the list of choices.
struct ReportPDFChoice {
    let title: LocalizedStringKey
    let make: @MainActor () async -> URL?
}

// The button that downloads a report as a PDF and opens the share sheet for it; it sits beside the date button. With one choice it makes that report at once, with more it first asks which one.
struct ReportPDFButton: View {
    @Environment(\.reportScale) private var scale
    let choices: [ReportPDFChoice]
    @State private var busy = false
    @State private var asking = false
    @State private var file: ReportPDFFile?
    @State private var failed = false

    var body: some View {
        Button {
            if choices.count == 1, let only = choices.first { start(only) } else { asking = true }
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
        .confirmationDialog("Pilih laporan yang mau diunduh", isPresented: $asking, titleVisibility: .visible) {
            ForEach(choices.indices, id: \.self) { index in
                Button(choices[index].title) { start(choices[index]) }
            }
            Button("Batal", role: .cancel) {}
        }
        .sheet(item: $file) { file in
            ReportShareSheet(url: file.url).ignoresSafeArea()
        }
        .alert("PDF belum bisa dibuat", isPresented: $failed) {
            Button("Mengerti", role: .cancel) {}
        }
    }

    private func start(_ choice: ReportPDFChoice) {
        Task {
            busy = true
            await Task.yield()
            let url = await choice.make()
            busy = false
            if let url { file = ReportPDFFile(url: url) } else { failed = true }
        }
    }
}
