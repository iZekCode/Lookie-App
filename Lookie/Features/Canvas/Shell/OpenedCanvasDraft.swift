//
//  OpenedCanvasDraft.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

// An unfinished painting read back from disk, paint included, ready to go on the easel.
nonisolated struct OpenedCanvasDraft: Sendable {
    var draft: CanvasDraft
    let paint: PaintCopy
}
