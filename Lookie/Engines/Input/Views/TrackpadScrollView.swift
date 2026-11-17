//
//  TrackpadScrollView.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 17/11/26.
//

import SwiftUI
import UIKit

// Lets two fingers on the iPad keyboard's trackpad (or a mouse wheel) scroll up and down; finger touches pass straight through to what lies below.
struct TrackpadScrollView: UIViewRepresentable {
    // Called with how many points the content moved up the screen.
    let onScroll: (CGFloat) -> Void
    // Called when the fingers lift, with how many points a second the content was moving up.
    let onEnd: (CGFloat) -> Void

    func makeUIView(context: Context) -> ScrollCatcher {
        let view = ScrollCatcher()
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan(_:)))
        pan.allowedScrollTypesMask = [.continuous, .discrete]
        pan.allowedTouchTypes = []
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ view: ScrollCatcher, context: Context) {
        context.coordinator.parent = self
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject {
        var parent: TrackpadScrollView
        private var last: CGFloat = 0

        init(parent: TrackpadScrollView) {
            self.parent = parent
        }

        @objc func pan(_ pan: UIPanGestureRecognizer) {
            let y = pan.translation(in: pan.view).y
            switch pan.state {
            case .began:
                last = 0
                fallthrough
            case .changed:
                parent.onScroll(last - y)
                last = y
            case .ended, .cancelled:
                parent.onEnd(-pan.velocity(in: pan.view).y)
                last = 0
            default:
                break
            }
        }
    }

    // Answers only to scroll events, so a finger touch goes on to the views behind it.
    final class ScrollCatcher: UIView {
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            if let event, event.type != .scroll { return nil }
            return super.hitTest(point, with: event)
        }
    }
}
