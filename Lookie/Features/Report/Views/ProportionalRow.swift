//
//  ProportionalRow.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 23/11/26.
//

import SwiftUI

// Puts views side by side so their widths keep a fixed ratio (1, 1, 2 gives a quarter, a quarter and a half); every view is as tall as the tallest one.
struct ProportionalRow: Layout {
    let weights: [CGFloat]
    var spacing: CGFloat = 0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        return CGSize(width: width, height: rowHeight(width: width, subviews: subviews))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let height = rowHeight(width: bounds.width, subviews: subviews)
        var x = bounds.minX
        for (index, subview) in subviews.enumerated() {
            let width = childWidth(index, total: bounds.width, count: subviews.count)
            subview.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading, proposal: ProposedViewSize(width: width, height: height))
            x += width + spacing
        }
    }

    private func childWidth(_ index: Int, total: CGFloat, count: Int) -> CGFloat {
        let sum = weights.prefix(count).reduce(0, +)
        guard sum > 0, index < weights.count else { return 0 }
        return max(0, total - spacing * CGFloat(count - 1)) * weights[index] / sum
    }

    private func rowHeight(width: CGFloat, subviews: Subviews) -> CGFloat {
        subviews.enumerated().map { index, subview in
            subview.sizeThatFits(ProposedViewSize(width: childWidth(index, total: width, count: subviews.count), height: nil)).height
        }.max() ?? 0
    }
}
