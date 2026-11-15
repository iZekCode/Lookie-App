//
//  ReviewDraft+Sample.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import CoreGraphics
import Foundation

// A made-up painting for previews and tests: a cream canvas with three blobs of paint on a clear sheet.
extension ReviewDraft {
    static func sample(templateID: String? = nil, now: Date = Date(), id: UUID = UUID()) -> ReviewDraft {
        let canvas = Toybox.image(width: 640, height: 400) { ctx in
            ctx.setFillColor(CGColor(red: 0.97, green: 0.94, blue: 0.86, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: 640, height: 400))
        }
        let paint = Toybox.image(width: 640, height: 400) { ctx in
            let blobs: [(CGRect, CGColor)] = [
                (CGRect(x: 80, y: 160, width: 200, height: 160), CGColor(red: 0.95, green: 0.25, blue: 0.3, alpha: 1)),
                (CGRect(x: 240, y: 90, width: 220, height: 170), CGColor(red: 0.2, green: 0.5, blue: 0.95, alpha: 1)),
                (CGRect(x: 400, y: 200, width: 160, height: 140), CGColor(red: 0.3, green: 0.75, blue: 0.35, alpha: 1)),
            ]
            for (rect, color) in blobs {
                ctx.setFillColor(color)
                ctx.fillEllipse(in: rect)
            }
        }
        let whole = Toybox.image(width: 640, height: 400) { ctx in
            if let canvas { ctx.draw(canvas, in: CGRect(x: 0, y: 0, width: 640, height: 400)) }
            if let paint { ctx.draw(paint, in: CGRect(x: 0, y: 0, width: 640, height: 400)) }
        }
        let photos = CanvasPhotos(whole: whole!, canvas: canvas!, paint: paint!)
        return ReviewDraft(id: id, photos: photos, stats: SessionStats(), templateID: templateID,
                           startedAt: now.addingTimeInterval(-120), endedAt: now)
    }
}
