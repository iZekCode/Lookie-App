//
//  LegalLinks.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// The privacy policy and the terms of use on the website; the app only links to them.
nonisolated enum LegalLinks {
    static let privacyPolicy = URL(string: "https://rona.example/privacy")!
    static let termsOfUse = URL(string: "https://rona.example/terms")!

    // Links inside a translated sentence use these short addresses, so each language keeps its own wording.
    static let privacyShortcut = "rona-link://privacy"
    static let termsShortcut = "rona-link://terms"

    // The real website address for a short address, or nil for any other link.
    static func destination(of link: URL) -> URL? {
        guard link.scheme == "rona-link" else { return nil }
        switch link.host {
        case "privacy": return privacyPolicy
        case "terms": return termsOfUse
        default: return nil
        }
    }
}
