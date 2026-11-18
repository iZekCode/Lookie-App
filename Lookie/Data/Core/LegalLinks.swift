//
//  LegalLinks.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// The privacy policy and the terms of use on the website; the app only links to them.
nonisolated enum LegalLinks {
    static let indonesianPrivacyPolicy = URL(string: "https://izekcode.github.io/lookie-site/privacy/")!
    static let indonesianTermsOfUse = URL(string: "https://izekcode.github.io/lookie-site/terms/")!
    static let englishPrivacyPolicy = URL(string: "https://izekcode.github.io/lookie-site/en/privacy/")!
    static let englishTermsOfUse = URL(string: "https://izekcode.github.io/lookie-site/en/terms/")!

    // The page in the language the app is showing: Indonesian for an Indonesian app, English for everything else.
    static var privacyPolicy: URL { privacyPolicy(language: Bundle.main.preferredLocalizations.first) }
    static var termsOfUse: URL { termsOfUse(language: Bundle.main.preferredLocalizations.first) }

    static func privacyPolicy(language: String?) -> URL {
        language == "id" ? indonesianPrivacyPolicy : englishPrivacyPolicy
    }

    static func termsOfUse(language: String?) -> URL {
        language == "id" ? indonesianTermsOfUse : englishTermsOfUse
    }

    // Links inside a translated sentence use these short addresses, so each language keeps its own wording.
    static let privacyShortcut = "lookie-link://privacy"
    static let termsShortcut = "lookie-link://terms"

    // The real website address for a short address, or nil for any other link.
    static func destination(of link: URL) -> URL? {
        guard link.scheme == "lookie-link" else { return nil }
        switch link.host {
        case "privacy": return privacyPolicy
        case "terms": return termsOfUse
        default: return nil
        }
    }
}
