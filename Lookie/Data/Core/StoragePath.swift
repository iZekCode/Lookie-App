//
//  StoragePath.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation

// Where a painting's picture is stored online.
nonisolated enum StoragePath {
    static func image(userID: UUID, paintingID: UUID) -> String {
        "\(userID.uuidString.lowercased())/\(paintingID.uuidString.lowercased()).png"
    }
}
