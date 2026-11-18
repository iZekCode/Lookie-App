//
//  LegalLinksTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct LegalLinksTests {
    @Test func theShortAddressesLeadToTheWebsitePages() throws {
        #expect(LegalLinks.destination(of: try #require(URL(string: LegalLinks.privacyShortcut))) == LegalLinks.privacyPolicy)
        #expect(LegalLinks.destination(of: try #require(URL(string: LegalLinks.termsShortcut))) == LegalLinks.termsOfUse)
    }

    @Test func theLanguageDecidesWhichPageOpens() {
        #expect(LegalLinks.privacyPolicy(language: "id") == LegalLinks.indonesianPrivacyPolicy)
        #expect(LegalLinks.termsOfUse(language: "id") == LegalLinks.indonesianTermsOfUse)
        #expect(LegalLinks.privacyPolicy(language: "en") == LegalLinks.englishPrivacyPolicy)
        #expect(LegalLinks.termsOfUse(language: "fr") == LegalLinks.englishTermsOfUse)
        #expect(LegalLinks.privacyPolicy(language: nil) == LegalLinks.englishPrivacyPolicy)
    }

    @Test func anyOtherLinkIsLeftToTheSystem() throws {
        #expect(LegalLinks.destination(of: try #require(URL(string: "https://example.com"))) == nil)
        #expect(LegalLinks.destination(of: try #require(URL(string: "lookie-link://unknown"))) == nil)
    }
}
