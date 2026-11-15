//
//  NicknameTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Testing
@testable import Lookie

struct NicknameTests {
    @Test func aPlainNameStaysTheSame() {
        #expect(Nickname.clean("Bintang") == "Bintang")
    }

    @Test func spacesAroundAndInsideAreTidied() {
        #expect(Nickname.clean("  Si   Kecil \n") == "Si Kecil")
    }

    @Test func anEmptyOrBlankNameMeansNone() {
        #expect(Nickname.clean("") == nil)
        #expect(Nickname.clean("   \n ") == nil)
    }

    @Test func aLongNameIsCutAtTwentyLetters() {
        let cleaned = Nickname.clean(String(repeating: "a", count: 30))
        #expect(cleaned == String(repeating: "a", count: 20))
    }

    @Test func aLetterMadeOfSeveralPartsIsNeverCutInHalf() {
        // A family emoji is one letter made of five Unicode scalars; four fit in 20, the fifth would not.
        let family = "👨‍👩‍👧"
        #expect(family.unicodeScalars.count == 5)
        let cleaned = Nickname.clean(String(repeating: family, count: 5))
        #expect(cleaned == String(repeating: family, count: 4))
        #expect((cleaned ?? "").unicodeScalars.count <= Nickname.maxLength)
    }
}
