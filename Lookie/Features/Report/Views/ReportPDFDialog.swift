//
//  ReportPDFDialog.swift
//  Lookie
//
//  Created by Rizki Laeli on 17/11/26.
//

import SwiftUI

// The glass panel over a dimmed page that asks which report to download: first the choices, and "Pilih lukisan" opens a list of the day's paintings to tick, as many as wanted.
struct ReportPDFDialog: View {
    private enum Step {
        case options, picking
    }

    let choices: [ReportPDFChoice]
    let picker: ReportPDFPicker?
    let onChoose: (ReportPDFChoice) -> Void
    let onPick: (Set<Painting.ID>) -> Void
    let onCancel: () -> Void

    // The height, and with it the size of the hand-written words, of the glass buttons on the artwork page ("Hapus", "Simpan", 240 wide); here the buttons are wider so a whole label fits on one line.
    private static let buttonHeight: CGFloat = 240 * 146.232 / 370.877
    private static let optionWidth: CGFloat = 560
    private static let pairWidth: CGFloat = 440

    @State private var step = Step.options
    @State private var ticked: Set<Painting.ID> = []
    @ScaledMetric(relativeTo: .largeTitle) private var growth: CGFloat = 1

    var body: some View {
        GeometryReader { proxy in
            let scale = proxy.size.width / 1561
            let grown = Theme.grown(growth)
            ZStack {
                Color.black.opacity(0.5)
                    .contentShape(Rectangle())
                    .onTapGesture {}
                VStack(spacing: 36 * scale * grown) {
                    Text(step == .options ? "Unduh laporan" : "Pilih lukisan")
                        .font(Theme.signFont(size: Theme.FontSize.title * scale))
                        .foregroundStyle(.black)
                        .boldened(.black, by: 1.2 * scale)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                        .accessibilityAddTraits(.isHeader)
                    if step == .options { options(scale: scale) } else { picking(scale: scale, height: proxy.size.height) }
                }
                .padding(.horizontal, 64 * scale * grown)
                .padding(.vertical, 52 * scale * grown)
                .frame(maxWidth: (step == .options ? 900 : 1240) * scale * grown)
                .glassPanel(cornerRadius: 52 * scale)
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onCancel)
        .onAppear { AccessibilityNotification.ScreenChanged(nil).post() }
    }

    // MARK: Choices

    private func options(scale: CGFloat) -> some View {
        VStack(spacing: 24 * scale) {
            ForEach(choices.indices, id: \.self) { index in
                GlassButton(title: choices[index].title, width: Self.optionWidth * scale, height: Self.buttonHeight * scale) { onChoose(choices[index]) }
            }
            if picker != nil {
                GlassButton(title: "Pilih lukisan", width: Self.optionWidth * scale, height: Self.buttonHeight * scale) { step = .picking }
            }
            GlassButton(title: "Batal", width: Self.optionWidth * scale, height: Self.buttonHeight * scale, action: onCancel)
        }
    }

    // MARK: Paintings to tick

    @ViewBuilder private func picking(scale: CGFloat, height: CGFloat) -> some View {
        if let picker {
            let everything = Set(picker.paintings.map(\.id))
            let allTicked = !everything.isEmpty && ticked == everything
            Button {
                ticked = allTicked ? [] : everything
            } label: {
                HStack(spacing: 14 * scale) {
                    Image(systemName: allTicked ? "checkmark.square.fill" : "square")
                        .scaledFont(size: 40 * scale, weight: .regular)
                        .accessibilityHidden(true)
                    Text("Pilih semua")
                        .font(Theme.signFont(size: 36 * scale))
                }
                .foregroundStyle(.black)
                .contentShape(Rectangle())
            }
            .buttonStyle(.tapSound)
            .accessibilityAddTraits(allTicked ? .isSelected : [])
            // The list takes only the room it needs, and scrolls once there are more paintings than fit.
            let grid = LazyVGrid(columns: [GridItem(.adaptive(minimum: 250 * scale * Theme.grown(growth)), spacing: 24 * scale)], spacing: 24 * scale) {
                ForEach(Array(picker.paintings.enumerated()), id: \.element.id) { index, painting in
                    ReportPDFPaintingCell(painting: painting, number: index + 1, isTicked: ticked.contains(painting.id), calendar: picker.calendar, scale: scale, thumbnail: picker.thumbnail) {
                        if ticked.contains(painting.id) { ticked.remove(painting.id) } else { ticked.insert(painting.id) }
                    }
                }
            }
            .padding(8 * scale)
            ScrollView { grid }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: min(620 * scale * Theme.grown(growth), height * 0.5))
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 32 * scale) { buttons(scale: scale) }
                VStack(spacing: 20 * scale) { buttons(scale: scale) }
            }
        }
    }

    @ViewBuilder private func buttons(scale: CGFloat) -> some View {
        GlassButton(title: "Kembali", width: Self.pairWidth * scale, height: Self.buttonHeight * scale) { step = .options }
        GlassButton(title: "Unduh (\(ticked.count))", width: Self.pairWidth * scale, height: Self.buttonHeight * scale) {
            if let picker { onPick(Set(picker.paintings.map(\.id)).intersection(ticked)) }
        }
        .disabled(ticked.isEmpty)
        .opacity(ticked.isEmpty ? 0.45 : 1)
    }
}

// One painting in the list: its picture with a round tick, and the time it was made.
private struct ReportPDFPaintingCell: View {
    let painting: Painting
    let number: Int
    let isTicked: Bool
    let calendar: Calendar
    let scale: CGFloat
    let thumbnail: @MainActor (Painting.ID) async -> CGImage?
    let toggle: () -> Void
    @State private var image: CGImage?

    var body: some View {
        Button(action: toggle) {
            VStack(spacing: 10 * scale) {
                Color.white
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .overlay {
                        if let image { Image(decorative: image, scale: 1).resizable().scaledToFill() }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous).stroke(.black.opacity(0.15), lineWidth: 1))
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: isTicked ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 40 * scale))
                            .foregroundStyle(isTicked ? ReportColors.blue : .black.opacity(0.4), .white)
                            .padding(8 * scale)
                            .accessibilityHidden(true)
                    }
                Text(PDFFormat.time(painting.paintedAt, calendar: calendar))
                    .font(Theme.signFont(size: 28 * scale))
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(10 * scale)
            .background(isTicked ? ReportColors.blue.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 20 * scale, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20 * scale, style: .continuous).stroke(isTicked ? ReportColors.blue : .clear, lineWidth: 3))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .task(id: painting.id) { image = await thumbnail(painting.id) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Lukisan nomor \(number)"))
        .accessibilityValue(Text(PDFFormat.time(painting.paintedAt, calendar: calendar)) + Text(", ") + Text(isTicked ? "Dipilih" : "Tidak dipilih"))
        .accessibilityHint("Ketuk dua kali untuk memilih")
        .accessibilityAddTraits(isTicked ? [.isButton, .isSelected] : .isButton)
    }
}
