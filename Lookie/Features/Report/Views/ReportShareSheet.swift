//
//  ReportShareSheet.swift
//  Lookie
//
//  Created by Rizki Laeli on 12/11/26.
//

import SwiftUI
import UIKit

// A finished PDF waiting to be shared; the sheet opens when one is set.
struct ReportPDFFile: Identifiable {
    let id = UUID()
    let url: URL
}

// The iPad's own share sheet for a file, which also holds Print, Save to Files and AirDrop.
struct ReportShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
