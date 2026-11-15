//
//  TemplateDesign.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// One picture to trace, as the template list shows it. The id is saved with paintings, so it never changes.
nonisolated struct TemplateDesign: Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let level: Int
    let art: OutlineArt
}
