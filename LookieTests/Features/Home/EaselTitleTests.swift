//
//  EaselTitleTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Testing
import UIKit
@testable import Lookie

struct EaselTitleTests {
    private func whitePicture() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 200, height: 300), format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 200, height: 300))
        }
    }

    // Counts the pixels in rows [from, to) that are not white.
    private func inkedPixels(_ image: UIImage, rows: Range<Int>) -> Int {
        guard let cg = image.cgImage, let data = cg.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return 0 }
        let perPixel = cg.bitsPerPixel / 8
        var count = 0
        for y in rows {
            for x in 0..<cg.width {
                let p = y * cg.bytesPerRow + x * perPixel
                if bytes[p] < 250 || bytes[p + 1] < 250 || bytes[p + 2] < 250 { count += 1 }
            }
        }
        return count
    }

    @Test func titleIsPaintedOnlyInTheTopHalf() {
        let result = EaselTitle.drawing(whitePicture(), title: "Lookie")
        #expect(result.size == CGSize(width: 200, height: 300))
        let inked = inkedPixels(result, rows: 0..<150)
        #expect(inked > 200)
        #expect(inked < 150 * 200 / 2)
        #expect(inkedPixels(result, rows: 150..<300) == 0)
    }
}
