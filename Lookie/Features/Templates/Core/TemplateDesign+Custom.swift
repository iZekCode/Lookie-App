//
//  TemplateDesign+Custom.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import simd

extension TemplateDesign {
    // A child-made template as a picture to trace, or nil when its saved outline cannot be drawn.
    init?(custom: CustomTemplate) {
        let eyes = custom.eyes.filter { $0.count == 2 }.map { SIMD2(Float($0[0]), Float($0[1])) }
        guard !custom.paths.isEmpty, TemplatePathCleaner.isDrawable(custom.paths, eyes: eyes) else { return nil }
        self.init(id: custom.templateID, title: custom.title, level: 1,
                  art: OutlineArt(paths: custom.paths, eyes: eyes, color: Paint.colors[0]))
    }
}
