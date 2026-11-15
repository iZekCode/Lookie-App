//
//  Nickname.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// Cleans the nickname a family types: no stray spaces or new lines, at most 20 letters, empty means none.
nonisolated enum Nickname {
    static let maxLength = 20

    static func clean(_ raw: String) -> String? {
        let words = raw.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        var result = ""
        var used = 0
        // The server counts Unicode scalars, so count those and never cut a letter in half.
        for character in words {
            let size = character.unicodeScalars.count
            if used + size > maxLength { break }
            result.append(character)
            used += size
        }
        return result.isEmpty ? nil : result
    }
}
