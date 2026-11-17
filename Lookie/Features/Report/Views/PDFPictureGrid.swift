//
//  PDFPictureGrid.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI

// The pictures of a report in rows and columns that fill the room: one picture is shown big, and the more pictures there are the smaller each one gets.
struct PDFPictureGrid: View {
    let images: [CGImage?]

    private static let spacing: CGFloat = 8
    // The shape every picture is planned in; a real picture of another shape simply sits inside its cell.
    private static let aspect: CGFloat = 4 / 3

    var body: some View {
        GeometryReader { proxy in
            let layout = Self.layout(count: images.count, in: proxy.size)
            VStack(spacing: Self.spacing) {
                ForEach(0..<layout.rows, id: \.self) { row in
                    HStack(spacing: Self.spacing) {
                        ForEach(row * layout.columns..<min(images.count, (row + 1) * layout.columns), id: \.self) { index in
                            cell(images[index], size: layout.cell)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // The picture keeps its own shape and fills as much of its cell as it can, so no empty bars show at its sides.
    private func cell(_ image: CGImage?, size: CGSize) -> some View {
        let shape = image.map { CGFloat($0.width) / CGFloat(max($0.height, 1)) } ?? Self.aspect
        let fitted = CGSize(width: min(size.width, size.height * shape), height: min(size.height, size.width / shape))
        return ZStack {
            if let image {
                Image(decorative: image, scale: 1).resizable().scaledToFill()
            } else {
                Text("Gambar tidak ditemukan")
                    .font(.system(size: 10))
                    .foregroundStyle(ReportColors.gray)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(width: fitted.width, height: fitted.height)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(ReportColors.line, lineWidth: 1))
        .frame(width: size.width, height: size.height)
    }

    // The number of columns that makes the pictures biggest, and the size of one cell.
    static func layout(count: Int, in size: CGSize) -> (columns: Int, rows: Int, cell: CGSize) {
        guard count > 0, size.width > 0, size.height > 0 else { return (1, 1, .zero) }
        var best = (columns: 1, rows: count, cell: CGSize.zero, fitted: CGFloat(-1))
        for columns in 1...count {
            let rows = (count + columns - 1) / columns
            let width = (size.width - CGFloat(columns - 1) * spacing) / CGFloat(columns)
            let height = (size.height - CGFloat(rows - 1) * spacing) / CGFloat(rows)
            guard width > 0, height > 0 else { continue }
            let fitted = min(width, height * aspect)
            if fitted > best.fitted { best = (columns, rows, CGSize(width: width, height: height), fitted) }
        }
        return (best.columns, best.rows, best.cell)
    }
}
