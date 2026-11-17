//
//  PointerTouchView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI
import UIKit

// A see-through layer that sees every finger on it at once (SwiftUI's drag gesture only follows one) and tells the pointer input where each one is.
struct PointerTouchView: UIViewRepresentable {
    let input: PointerInput

    func makeUIView(context: Context) -> PointerTouchLayer {
        let view = PointerTouchLayer()
        view.input = input
        return view
    }

    func updateUIView(_ view: PointerTouchLayer, context: Context) {
        view.input = input
    }
}

final class PointerTouchLayer: UIView {
    var input: PointerInput?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { report(touches) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { report(touches) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { release(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { release(touches) }

    private func report(_ touches: Set<UITouch>) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        for touch in touches {
            let point = touch.location(in: self)
            input?.touch(id: ObjectIdentifier(touch).hashValue,
                         at: SIMD2(Float(point.x / bounds.width), Float(point.y / bounds.height)))
        }
    }

    private func release(_ touches: Set<UITouch>) {
        for touch in touches { input?.lift(id: ObjectIdentifier(touch).hashValue) }
    }
}
