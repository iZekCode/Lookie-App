//
//  DailyReportView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

// The "Aktivitas Harian" page: the paintings of one day and the numbers of the chosen painting.
struct DailyReportView: View {
    let stage: ReportStage
    let router: AppRouter

    var body: some View {
        Text("Aktivitas Harian").frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
