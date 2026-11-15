//
//  CustomTemplateTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation
import Testing
@testable import Lookie

struct CustomTemplateTests {
    @Test func templateIDRoundTrips() {
        let template = CustomTemplate(title: "Kucing", paths: ["M 0 0 L 9 9"], createdAt: Date())
        #expect(template.templateID.hasPrefix("custom-"))
        #expect(CustomTemplate.id(fromTemplateID: template.templateID) == template.id)
    }

    @Test func authoredIDsAreNotCustom() {
        #expect(CustomTemplate.id(fromTemplateID: "tpl-easy-02-apel") == nil)
        #expect(CustomTemplate.id(fromTemplateID: "custom-not-a-uuid") == nil)
    }

    @Test func rowKeepsEveryField() {
        let template = CustomTemplate(title: "Roket", paths: ["M 0 0 L 9 9"], eyes: [[1, 2]],
                                      createdAt: Date(timeIntervalSince1970: 10), deletedAt: Date(timeIntervalSince1970: 20))
        #expect(CustomTemplateRow(template, userID: UUID()).template == template)
    }
}
