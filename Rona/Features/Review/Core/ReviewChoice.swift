//
//  ReviewChoice.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// The two things a child can do on the review page; the raw value is the button's id for hover-and-hold.
nonisolated enum ReviewChoice: String, CaseIterable, Sendable {
    case save
    case again
}
