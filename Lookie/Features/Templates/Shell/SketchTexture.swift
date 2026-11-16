//
//  SketchTexture.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import SwiftUI

// Draws a template's outline on a white card as a picture, so it can lie on the paper of a 3D frame; each picture is drawn once and kept.
@MainActor
enum SketchTexture {
    private static var cache: [String: UIImage] = [:]

    static func image(for design: TemplateDesign, side: CGFloat = 400) -> UIImage? {
        if let kept = cache[design.id] { return kept }
        let card = ZStack {
            Color.white
            TemplateSketchView(design: design).padding(side * 0.06)
        }
        .frame(width: side * 1.6, height: side)
        guard let image = render(card) else { return nil }
        cache[design.id] = image
        return image
    }

    // The card of the "Buat Sendiri" cell: a plus and the words.
    static func createCard(side: CGFloat = 400) -> UIImage? {
        if let kept = cache["create"] { return kept }
        let card = ZStack {
            Color.white
            VStack(spacing: side * 0.04) {
                Image(systemName: "plus").font(.system(size: side * 0.34, weight: .bold))
                Text("Buat Sendiri").font(Theme.signFont(size: side * 0.14))
            }
            .foregroundStyle(.black)
        }
        .frame(width: side * 1.6, height: side)
        guard let image = render(card) else { return nil }
        cache["create"] = image
        return image
    }

    // A photo a child picked, as big as it fits on a white card, so it keeps its shape on the paper; not kept.
    static func photoCard(_ photo: CGImage, side: CGFloat = 400) -> UIImage? {
        let card = ZStack {
            Color.white
            Image(decorative: photo, scale: 1).resizable().scaledToFit().padding(side * 0.04)
        }
        .frame(width: side * 1.6, height: side)
        return render(card)
    }

    private static func render(_ view: some View) -> UIImage? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return renderer.uiImage
    }
}
