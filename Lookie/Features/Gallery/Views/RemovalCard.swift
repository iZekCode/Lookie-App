//
//  RemovalCard.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// The question before a painting goes away, on the wooden yes or no board: "Batal" keeps it and "Ya" removes it.
struct RemovalCard: View {
    let stage: GalleryStage

    var body: some View {
        SignDialog(title: "Hapus lukisan ini?", confirm: {
            Task { await stage.confirmRemoval() }
        }, cancel: stage.cancelRemoval)
    }
}
