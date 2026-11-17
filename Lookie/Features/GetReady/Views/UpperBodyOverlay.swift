//
//  UpperBodyOverlay.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// A see-through figure with raised open hands for the child to sit or stand in; each piece is red until the iPad sees that part of the body, then green.
struct UpperBodyOverlay: View {
    let seen: Set<UpperBodyPart>
    let shoulderWidth: CGFloat
    let shoulderCenter: CGPoint

    static let found = Color(red: 0.2, green: 0.85, blue: 0.4)
    static let missing = Color(red: 0.86, green: 0.2, blue: 0.27)

    // The drawing is 802 by 808 points; the shoulders are 330 apart, and their middle sits at (401, 300).
    static let drawingSize = CGSize(width: 802, height: 808)
    static let drawingShoulderWidth: CGFloat = 330
    static let drawingShoulderCenter = CGPoint(x: 401, y: 300)

    var body: some View {
        let k = shoulderWidth / Self.drawingShoulderWidth
        let size = CGSize(width: Self.drawingSize.width * k, height: Self.drawingSize.height * k)
        return ZStack {
            ForEach(UpperBodyPart.allCases, id: \.self) { part in
                Image(part.fillAsset)
                    .resizable()
                    .renderingMode(.template)
                    .foregroundStyle(color(part).opacity(0.7))
            }
            Image("bodyOutline")
                .resizable()
                .opacity(0.85)
        }
        .frame(width: size.width, height: size.height)
        .position(x: shoulderCenter.x + (size.width / 2 - Self.drawingShoulderCenter.x * k),
                  y: shoulderCenter.y + (size.height / 2 - Self.drawingShoulderCenter.y * k))
        .animation(.easeOut(duration: 0.2), value: seen)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func color(_ part: UpperBodyPart) -> Color { seen.contains(part) ? Self.found : Self.missing }
}

private extension UpperBodyPart {
    var fillAsset: String {
        switch self {
        case .head: "bodyHead"
        case .torso: "bodyTorso"
        case .leftUpperArm: "bodyLeftUpperArm"
        case .leftForearm: "bodyLeftForearm"
        case .leftHand: "bodyLeftHand"
        case .rightUpperArm: "bodyRightUpperArm"
        case .rightForearm: "bodyRightForearm"
        case .rightHand: "bodyRightHand"
        }
    }
}

#Preview {
    UpperBodyOverlay(seen: [.head, .torso, .leftUpperArm, .leftForearm, .rightHand],
                     shoulderWidth: 240, shoulderCenter: CGPoint(x: 500, y: 420))
        .frame(width: 1000, height: 800)
        .background(.gray)
}
