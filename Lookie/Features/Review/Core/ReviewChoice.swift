//
//  ReviewChoice.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// The things a child can do on the review page; the raw value is the button's id for hover-and-hold. `again` is the back arrow (paint more); `discard` is "Hapus" once the child said yes, and throws the painting away.
nonisolated enum ReviewChoice: String, CaseIterable, Sendable {
    case save
    case again
    case discard
}
