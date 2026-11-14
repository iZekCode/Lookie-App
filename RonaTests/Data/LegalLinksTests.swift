//
//  LegalLinksTests.swift
//  RonaTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Rona

struct LegalLinksTests {
    @Test func theShortAddressesLeadToTheWebsitePages() throws {
        #expect(LegalLinks.destination(of: try #require(URL(string: LegalLinks.privacyShortcut))) == LegalLinks.privacyPolicy)
        #expect(LegalLinks.destination(of: try #require(URL(string: LegalLinks.termsShortcut))) == LegalLinks.termsOfUse)
    }

    @Test func anyOtherLinkIsLeftToTheSystem() throws {
        #expect(LegalLinks.destination(of: try #require(URL(string: "https://example.com"))) == nil)
        #expect(LegalLinks.destination(of: try #require(URL(string: "rona-link://unknown"))) == nil)
    }
}
