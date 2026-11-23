//
//  ReportInsightText.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import Foundation

// The plain sentences a parent reads under a report card, one sentence for the main thing the insight types in `Core/` found.
enum ReportInsightText {
    // MARK: Hand dominance

    static func dominance(_ insight: DominanceInsight) -> String {
        switch insight {
        case .balanced:
            String(localized: "Bagus! Anak menggunakan tangan kiri dan kanannya dengan seimbang.")
        case .leaning(.left):
            String(localized: "Anak lebih sering melukis dengan tangan kiri, tetapi tangan kanannya juga ikut bergerak. Ini merupakan hal yang wajar.")
        case .leaning(.right):
            String(localized: "Anak lebih sering melukis dengan tangan kanan, tetapi tangan kirinya juga ikut bergerak. Ini merupakan hal yang wajar.")
        case .strong(.left):
            String(localized: "Anak lebih sering menggunakan tangan kiri saat melukis. Selanjutnya, bisa ajak anak mencoba melukis dengan tangan kanan juga ya.")
        case .strong(.right):
            String(localized: "Anak lebih sering menggunakan tangan kanan saat melukis. Selanjutnya, bisa ajak anak mencoba melukis dengan tangan kiri juga ya.")
        }
    }

    static let dominanceNoActivity = String(localized: "Saat ini, belum ada aktivitas yang tercatat.")

    // MARK: Heatmap

    // A short story about the whole painting, the same whatever Semua, Kiri or Kanan is chosen: which hand was used more, then the one thing worth a note. It starts with "Bagus!" only when the hands were used evenly and neither stayed in one area.
    static func heatmap(_ insight: HeatmapInsight) -> String {
        guard let right = insight.hands[.right], let left = insight.hands[.left] else { return "" }

        if right.area != nil, left.area == nil {
            return String(localized: "Anak lebih banyak melukis menggunakan tangan kanan. Sesekali, ajak anak menggunakan tangan kiri juga ya agar kedua tangannya mendapat kesempatan untuk bergerak.")
        }
        if left.area != nil, right.area == nil {
            return String(localized: "Anak lebih banyak melukis menggunakan tangan kiri. Sesekali, ajak anak menggunakan tangan kanan juga ya agar kedua tangannya mendapat kesempatan untuk bergerak.")
        }
        guard let rightArea = right.area, let leftArea = left.area else { return "" }

        var story: String
        switch (right.use, left.use) {
        case (.more, _):
            story = String(localized: "Anak lebih banyak menggunakan tangan kanan daripada tangan kiri. Selanjutnya bisa ajak anak lebih sering menggunakan tangan kirinya agar kedua tangannya mendapat kesempatan untuk bergerak.")
        case (_, .more):
            story = String(localized: "Anak lebih banyak menggunakan tangan kiri daripada tangan kanan. Selanjutnya bisa ajak anak untuk lebih sering menggunakan tangan kanan ya agar kedua tangannya mendapat kesempatan untuk bergerak.")
        default:
            story = String(localized: "Anak menggunakan kedua tangannya dengan seimbang.")
        }

        let focused = (rightArea.reach == .focused, leftArea.reach == .focused)
        if focused == (false, false), right.use == .equal, left.use == .equal { story = String(localized: "Bagus!") + " " + story }

        let note: String? = switch focused {
        case (true, true): String(localized: "Gerakan kedua tangan masih terkumpul di satu area. Yuk, ajak anak melukis di bagian kanvas yang lain!")
        case (true, false): String(localized: "Gerakan tangan kanan masih terkumpul di satu area. Yuk, ajak anak mencoba melukis di bagian kanvas yang lain!")
        case (false, true): String(localized: "Gerakan tangan kiri masih terkumpul di satu area. Yuk, ajak anak mencoba melukis di bagian kanvas yang lain!")
        case (false, false): crossingNote(rightArea, leftArea)
        }
        return [story, note].compactMap { $0 }.joined(separator: "\n")
    }

    private static func crossingNote(_ right: HeatmapInsight.Area, _ left: HeatmapInsight.Area) -> String? {
        switch (right.crossesMiddle, left.crossesMiddle) {
        case (true, true): String(localized: "Kedua tangan anak sudah menjangkau sisi seberang kanvas. Bagus! Ini menunjukkan kedua sisi tubuh ikut terlibat dalam aktivitas melukis.")
        case (true, false): String(localized: "Bagus! Tangan kanan anak sudah menjangkau hingga ke sisi kiri kanvas. Ini dapat melatih koordinasi antara kedua sisi tubuh.")
        case (false, true): String(localized: "Bagus! Tangan kiri anak sudah menjangkau hingga ke sisi kanan kanvas. Ini dapat melatih koordinasi antara kedua sisi tubuh.")
        case (false, false): right.reach == .wide && left.reach == .wide ? String(localized: "Kedua tangan tidak melewati garis tengah, tetapi jangkauan anak sudah meluas ke berbagai area kanvas.") : nil
        }
    }

    static let heatmapTooShort = String(localized: "Durasi melukis masih terlalu singkat. Coba ajak anak melukis sedikit lebih lama ya.")

    // MARK: Arm lift

    // The one finding that matters most: a limited lift first, then one arm clearly higher, then how high the arms went.
    static func rom(_ insight: RomInsight) -> String {
        switch (insight.level, insight.higher) {
        case (.limited, _):
            String(localized: "Lengan anak belum banyak terangkat ke samping. Coba pilih template dengan gambar yang tinggi supaya anak mau menjangkau lebih tinggi.")
        case (_, .left?):
            String(localized: "Lengan kiri anak terangkat lebih tinggi dibandingkan lengan kanan. Yuk, ajak anak melukis di bagian atas kanvas menggunakan lengan kanan juga.")
        case (_, .right?):
            String(localized: "Lengan kanan anak terangkat lebih tinggi dibandingkan lengan kiri. Yuk, ajak anak melukis di bagian atas kanvas menggunakan lengan kiri juga.")
        case (.fair, nil):
            String(localized: "Lengan anak sudah terangkat cukup baik.")
        case (.functional, nil):
            String(localized: "Lengan anak sudah dapat terangkat hingga kisaran yang dibutuhkan untuk aktivitas sehari-hari.")
        case (.high, nil):
            String(localized: "Lengan anak sudah dapat terangkat tinggi ke samping.")
        }
    }

    static let romNotMeasured = String(localized: "Sudut lengan belum terukur. Pastikan bahu dan lengan anak terlihat kamera, misalnya dengan duduk agak jauh dari iPad.")

    static let romTrendTooShort = String(localized: "Data belum cukup untuk melihat perkembangan tinggi jangkauan lengan anak.")

    static func romTrend(_ insight: RomTrendInsight, side: Side) -> String {
        let degrees = insight.degrees
        switch (side, insight.direction) {
        case (.right, .up): return String(localized: "Lengan kanan anak semakin tinggi saat melukis, meningkat sekitar \(degrees)° dibandingkan awal periode.")
        case (.right, .steady): return String(localized: "Tinggi jangkauan lengan kanan anak relatif stabil sepanjang periode ini.")
        case (.right, .down): return String(localized: "Tinggi jangkauan lengan kanan anak menurun sekitar \(degrees)° dibandingkan awal periode. Yuk, ajak anak mencoba melukis dengan jangkauan yang lebih tinggi lagi.")
        case (.left, .up): return String(localized: "Lengan kiri anak semakin tinggi saat melukis, meningkat sekitar \(degrees)° dibandingkan awal periode.")
        case (.left, .steady): return String(localized: "Tinggi jangkauan lengan kiri anak relatif stabil sepanjang periode ini.")
        case (.left, .down): return String(localized: "Tinggi jangkauan lengan kiri anak menurun sekitar \(degrees)° dibandingkan awal periode. Yuk, ajak anak mencoba melukis dengan jangkauan yang lebih tinggi lagi.")
        }
    }
}
