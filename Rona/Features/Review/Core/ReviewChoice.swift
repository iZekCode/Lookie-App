//
//  ReviewChoice.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// The things a child can do on the review page; the raw value is the button's id for hover-and-hold. `again` is the back arrow (paint more); `replay` is "Ulangi" and is not a way out of the page.
nonisolated enum ReviewChoice: String, CaseIterable, Sendable {
    case save
    case again
    case replay
}
