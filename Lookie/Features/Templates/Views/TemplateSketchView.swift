//
//  TemplateSketchView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// A small drawing of a template's outline as a dashed line, in the colour its author picked.
struct TemplateSketchView: View {
    let sketch: TemplateSketch
    let color: Color

    init(design: TemplateDesign) {
        sketch = TemplateSketch(art: design.art)
        let c = design.art.color
        color = Color(red: Double(c.x), green: Double(c.y), blue: Double(c.z))
    }

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let origin = CGPoint(x: (size.width - side) / 2, y: (size.height - side) / 2)
            func place(_ p: CGPoint) -> CGPoint { CGPoint(x: origin.x + p.x * side, y: origin.y + p.y * side) }
            var path = Path()
            for line in sketch.lines {
                guard let first = line.first else { continue }
                path.move(to: place(first))
                for point in line.dropFirst() { path.addLine(to: place(point)) }
            }
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: [14, 11]))
            for eye in sketch.eyes {
                let p = place(eye)
                context.fill(Path(ellipseIn: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10)), with: .color(Theme.ink))
            }
        }
        .accessibilityHidden(true)
    }
}
