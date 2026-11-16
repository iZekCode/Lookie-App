//
//  RemovalCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The question before a painting goes away, on the glass yes or no question: "Batal" keeps it and "Ya" removes it.
struct RemovalCard: View {
    let stage: GalleryStage

    var body: some View {
        GlassDialog(title: "Hapus lukisan ini?", confirm: {
            Task { await stage.confirmRemoval() }
        }, cancel: stage.cancelRemoval)
    }
}
