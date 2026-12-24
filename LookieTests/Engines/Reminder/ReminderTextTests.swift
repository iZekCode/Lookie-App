//
//  ReminderTextTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 24/12/26.
//

import Foundation
import Testing
@testable import Lookie

@MainActor
struct ReminderTextTests {
    @Test(arguments: [("id", "Ada tantangan baru hari ini. Siap melukis?"),
                      ("en", "There's a new challenge today. Ready to paint?")])
    func theReminderIsTranslated(language: String, text: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        #expect(bundle.localizedString(forKey: SystemReminderCenter.textKey, value: "missing", table: nil) == text)
    }
}
