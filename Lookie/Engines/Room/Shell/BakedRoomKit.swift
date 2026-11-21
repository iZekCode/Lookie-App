//
//  BakedRoomKit.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import os
import UIKit

// Finding the baked rooms' files and pictures in the app bundle, shared by the home room and the gallery rooms.
enum BakedRoomKit {
    // Loads every picture of a look, decoded ahead so the first frame with them does not stall; nil when one is missing.
    static func pictures(_ files: [String: String], folder: String, log: Logger) async -> [String: UIImage]? {
        var loaded: [String: UIImage] = [:]
        for (atlas, file) in files {
            guard let url = url(for: file, folder: folder) else {
                log.error("\(file) is not in the app bundle")
                return nil
            }
            let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                guard let image = UIImage(contentsOfFile: url.path) else { return nil }
                return await image.byPreparingForDisplay() ?? image
            }.value
            guard let image else {
                log.error("\(file) did not load")
                return nil
            }
            loaded[atlas] = image
        }
        return loaded
    }

    static func url(for path: String, folder: String) -> URL? {
        let file = (path as NSString).lastPathComponent
        let name = (file as NSString).deletingPathExtension, ext = (file as NSString).pathExtension
        let inner = (path as NSString).deletingLastPathComponent
        let folders = inner.isEmpty ? [folder, nil] : ["\(folder)/\(inner)", inner, folder, nil]
        return folders.lazy.compactMap { Bundle.main.url(forResource: name, withExtension: ext, subdirectory: $0) }.first
    }
}
