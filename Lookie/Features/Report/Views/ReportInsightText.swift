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
            String(localized: "Anak memakai tangan kiri dan kanan hampir sama banyak. Bagus, artinya kedua tangannya aktif.")
        case .leaning(.left):
            String(localized: "Anak lebih sering melukis dengan tangan kiri, tapi tangan kanannya juga ikut bergerak. Ini wajar.")
        case .leaning(.right):
            String(localized: "Anak lebih sering melukis dengan tangan kanan, tapi tangan kirinya juga ikut bergerak. Ini wajar.")
        case .strong(.left):
            String(localized: "Anak hampir selalu melukis dengan tangan kiri. Ini wajar karena kebanyakan anak punya tangan dominan. Sesekali ajak ia mencoba tangan kanan juga.")
        case .strong(.right):
            String(localized: "Anak hampir selalu melukis dengan tangan kanan. Ini wajar karena kebanyakan anak punya tangan dominan. Sesekali ajak ia mencoba tangan kiri juga.")
        }
    }

    // MARK: Heatmap

    // A short story about the whole painting, the same whatever Semua, Kiri or Kanan is chosen: how the hands were used and where, then the one thing worth a note. It starts with "Bagus!" only when the hands were used evenly (45 to 55 percent each) and neither stayed in one area.
    static func heatmap(_ insight: HeatmapInsight) -> String {
        guard let right = insight.hands[.right], let left = insight.hands[.left] else { return "" }
        let rightName = String(localized: "Tangan kanan").lowercased()
        let leftName = String(localized: "Tangan kiri").lowercased()

        // One hand did all the painting.
        if let area = right.area, left.area == nil {
            return String(localized: "Anak melukis hampir hanya dengan \(rightName), paling banyak di \(zone(area.zone)) kanvas. Coba ajak anak memakai \(leftName) juga supaya kedua tangannya terlatih.")
        }
        if let area = left.area, right.area == nil {
            return String(localized: "Anak melukis hampir hanya dengan \(leftName), paling banyak di \(zone(area.zone)) kanvas. Coba ajak anak memakai \(rightName) juga supaya kedua tangannya terlatih.")
        }
        guard let rightArea = right.area, let leftArea = left.area else { return "" }

        let rightZone = zone(rightArea.zone), leftZone = zone(leftArea.zone)
        var story: String
        switch (right.use, left.use) {
        case (.more, _):
            story = String(localized: "Anak lebih banyak memakai \(rightName), paling banyak di \(rightZone) kanvas, sementara \(leftName) paling banyak di \(leftZone) kanvas.")
        case (_, .more):
            story = String(localized: "Anak lebih banyak memakai \(leftName), paling banyak di \(leftZone) kanvas, sementara \(rightName) paling banyak di \(rightZone) kanvas.")
        default:
            story = String(localized: "Anak memakai kedua tangannya dengan seimbang. Tangan kanan paling banyak di \(rightZone) kanvas, tangan kiri di \(leftZone) kanvas.")
        }

        let focused = (rightArea.reach == .focused, leftArea.reach == .focused)
        if focused == (false, false), right.use == .equal, left.use == .equal { story = String(localized: "Bagus!") + " " + story }

        let note: String? = switch focused {
        case (true, true): String(localized: "Gerakan kedua tangan masih terkumpul di satu area. Ajak anak melukis di bagian kanvas yang lain.")
        case (true, false): String(localized: "Gerakan \(rightName) masih terkumpul di satu area. Ajak anak melukis di bagian kanvas yang lain.")
        case (false, true): String(localized: "Gerakan \(leftName) masih terkumpul di satu area. Ajak anak melukis di bagian kanvas yang lain.")
        case (false, false): crossingNote(rightArea, leftArea)
        }
        return [story, note].compactMap { $0 }.joined(separator: "\n")
    }

    // The nice extra: a hand reaching the other side, or both hands spreading wide.
    private static func crossingNote(_ right: HeatmapInsight.Area, _ left: HeatmapInsight.Area) -> String? {
        switch (right.crossesMiddle, left.crossesMiddle) {
        case (true, true): String(localized: "Kedua tangannya bahkan sampai menjangkau sisi seberang kanvas, bagus untuk kerja sama kedua sisi tubuh.")
        case (true, false): String(localized: "Tangan kanannya bahkan sampai menjangkau sisi kiri kanvas, bagus untuk kerja sama kedua sisi tubuh.")
        case (false, true): String(localized: "Tangan kirinya bahkan sampai menjangkau sisi kanan kanvas, bagus untuk kerja sama kedua sisi tubuh.")
        case (false, false): right.reach == .wide && left.reach == .wide ? String(localized: "Gerakannya pun menyebar luas ke seluruh kanvas.") : nil
        }
    }

    private static func zone(_ zone: HeatmapInsight.Zone) -> String {
        switch zone {
        case .topLeft: String(localized: "bagian kiri atas")
        case .top: String(localized: "bagian atas")
        case .topRight: String(localized: "bagian kanan atas")
        case .left: String(localized: "sisi kiri")
        case .center: String(localized: "bagian tengah")
        case .right: String(localized: "sisi kanan")
        case .bottomLeft: String(localized: "bagian kiri bawah")
        case .bottom: String(localized: "bagian bawah")
        case .bottomRight: String(localized: "bagian kanan bawah")
        }
    }

    static let heatmapTooShort = String(localized: "Lukisannya terlalu singkat, jadi pola geraknya belum bisa dibaca.")

    // MARK: Arm lift

    // The one finding that matters most: a limited lift first, then one arm clearly higher, then how high the arms went.
    static func rom(_ insight: RomInsight) -> String {
        switch (insight.level, insight.higher) {
        case (.limited, _):
            String(localized: "Lengan anak belum banyak terangkat ke samping. Coba pilih template dengan gambar yang tinggi supaya anak mau menjangkau lebih tinggi.")
        case (_, .left?):
            String(localized: "Lengan kiri terangkat lebih tinggi daripada lengan kanan. Ajak anak melukis di bagian atas dengan lengan kanan juga.")
        case (_, .right?):
            String(localized: "Lengan kanan terangkat lebih tinggi daripada lengan kiri. Ajak anak melukis di bagian atas dengan lengan kiri juga.")
        case (.fair, nil):
            String(localized: "Lengan anak sudah terangkat cukup baik. Coba pilih template dengan gambar yang tinggi supaya anak menjangkau lebih tinggi lagi.")
        case (.functional, nil):
            String(localized: "Lengan anak terangkat setinggi yang dibutuhkan untuk kegiatan sehari-hari.")
        case (.high, nil):
            String(localized: "Lengan anak terangkat tinggi sekali ke samping. Jangkauan lengannya sangat baik.")
        }
    }

    static let romNotMeasured = String(localized: "Sudut lengan belum terukur. Pastikan bahu dan lengan anak terlihat kamera, misalnya dengan duduk agak jauh dari iPad.")

    static let romTrendTooShort = String(localized: "Data belum cukup untuk melihat perkembangan tinggi angkatan lengan. Coba lagi setelah beberapa hari melukis.")

    static func romTrend(_ insight: RomTrendInsight, side: Side) -> String {
        let degrees = insight.degrees
        switch (side, insight.direction) {
        case (.right, .up): return String(localized: "Lengan kanan anak makin tinggi: naik sekitar \(degrees)° dari awal periode. Perkembangan yang bagus!")
        case (.right, .steady): return String(localized: "Tinggi angkatan lengan kanan anak stabil sepanjang periode ini.")
        case (.right, .down): return String(localized: "Tinggi angkatan lengan kanan anak turun sekitar \(degrees)° dari awal periode. Ajak anak melukis lebih tinggi lagi.")
        case (.left, .up): return String(localized: "Lengan kiri anak makin tinggi: naik sekitar \(degrees)° dari awal periode. Perkembangan yang bagus!")
        case (.left, .steady): return String(localized: "Tinggi angkatan lengan kiri anak stabil sepanjang periode ini.")
        case (.left, .down): return String(localized: "Tinggi angkatan lengan kiri anak turun sekitar \(degrees)° dari awal periode. Ajak anak melukis lebih tinggi lagi.")
        }
    }
}
