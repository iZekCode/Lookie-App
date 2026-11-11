//
//  SetupSceneView.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 11/11/26.
//

import SwiftUI

// The first picture, drawn like a pencil sketch: a child stands the iPad on a table, then steps back into the camera's view; after three times round it moves on by itself.
struct SetupSceneView: View {
    let size: CGSize
    let scale: CGFloat
    let finish: () -> Void

    @State private var stepBack: Bool

    init(size: CGSize, scale: CGFloat, startsStepped: Bool = false, finish: @escaping () -> Void) {
        self.size = size
        self.scale = scale
        self.finish = finish
        _stepBack = State(initialValue: startsStepped)
    }

    static let loops = 3
    static let sceneDuration: TimeInterval = 2.2
    static let ink = Color(red: 0.5, green: 0.27, blue: 0.2)
    static let paper = Color(red: 1, green: 0.97, blue: 0.84)
    static let seen = Color(red: 0.1, green: 0.88, blue: 0.5)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Self.paper
            RoundedRectangle(cornerRadius: 40 * scale)
                .strokeBorder(Color(red: 0.98, green: 0.87, blue: 0.55), lineWidth: 18 * scale)
                .padding(20 * scale)
            scene
        }
        .frame(width: size.width, height: size.height)
        .task {
            for shown in 1...Self.loops * 2 {
                try? await Task.sleep(for: .seconds(Self.sceneDuration))
                if Task.isCancelled { return }
                if shown == Self.loops * 2 {
                    finish()
                } else {
                    withAnimation(.easeInOut(duration: 0.7)) { stepBack.toggle() }
                }
            }
        }
    }

    private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * scale, y: y * scale) }

    private var scene: some View {
        ZStack(alignment: .topLeading) {
            viewCone
                .opacity(stepBack ? 1 : 0)
            table
            SketchChild(pose: .resting, height: 600 * scale)
                .position(p(330, 610))
                .opacity(stepBack ? 1 : 0)
                .offset(x: stepBack ? 0 : 80 * scale)
            SketchChild(pose: .reaching, height: 600 * scale)
                .position(p(965, 610))
                .opacity(stepBack ? 0 : 1)
                .offset(x: stepBack ? -80 * scale : 0)
            tablet
            Image(systemName: "checkmark")
                .font(.system(size: 110 * scale, weight: .black))
                .foregroundStyle(Color(red: 0.05, green: 0.6, blue: 0.2))
                .position(p(330, 230))
                .opacity(stepBack ? 1 : 0)
                .scaleEffect(stepBack ? 1 : 0.4, anchor: .center)
        }
        .accessibilityHidden(true)
    }

    // MARK: Table and iPad

    private var table: some View {
        let top = Path { path in
            path.move(to: p(1150, 640))
            path.addLine(to: p(1330, 640))
            path.addLine(to: p(1470, 830))
            path.addLine(to: p(1180, 830))
            path.closeSubpath()
        }
        let front = Path(CGRect(x: 1180 * scale, y: 830 * scale, width: 290 * scale, height: 220 * scale))
        let hatch = Path { path in
            for i in stride(from: -220, through: 290, by: 26) {
                let x = 1180 + CGFloat(i)
                path.move(to: p(x, 1050))
                path.addLine(to: p(x + 220, 830))
            }
        }
        return ZStack(alignment: .topLeading) {
            top.fill(Self.paper)
            hatch
                .stroke(Self.ink.opacity(0.35), lineWidth: 2.5 * scale)
                .clipShape(front)
            Pencil(path: top, scale: scale)
            Pencil(path: front, scale: scale)
        }
    }

    // The iPad leans on the table with its screen and camera turned toward the child.
    private var tablet: some View {
        let outline = Path { path in
            path.move(to: p(1195, 470))
            path.addLine(to: p(1290, 600))
            path.addLine(to: p(1215, 770))
            path.addLine(to: p(1120, 640))
            path.closeSubpath()
        }
        let screen = Path { path in
            path.move(to: p(1197, 500))
            path.addLine(to: p(1268, 600))
            path.addLine(to: p(1213, 735))
            path.addLine(to: p(1142, 637))
            path.closeSubpath()
        }
        return ZStack(alignment: .topLeading) {
            outline.fill(Self.seen)
            screen.fill(.white)
            Pencil(path: outline, scale: scale, width: 4)
            Circle()
                .fill(Self.ink)
                .frame(width: 12 * scale, height: 12 * scale)
                .position(p(1160, 620))
        }
    }

    private var viewCone: some View {
        let cone = Path { path in
            path.move(to: p(1160, 620))
            path.addLine(to: p(150, 300))
            path.addQuadCurve(to: p(150, 1000), control: p(70, 650))
            path.closeSubpath()
        }
        let edges = Path { path in
            path.move(to: p(1160, 620))
            path.addLine(to: p(150, 300))
            path.move(to: p(1160, 620))
            path.addLine(to: p(150, 1000))
        }
        return ZStack(alignment: .topLeading) {
            cone.fill(LinearGradient(colors: [Self.seen.opacity(0.45), Self.seen.opacity(0.12)],
                                     startPoint: .trailing, endPoint: .leading))
            edges.stroke(Self.ink.opacity(0.85),
                         style: StrokeStyle(lineWidth: 6 * scale, lineCap: .round, dash: [30 * scale, 18 * scale]))
        }
    }
}

// A line drawn twice, a little apart, so it looks like pencil on paper.
private struct Pencil: View {
    let path: Path
    let scale: CGFloat
    var width: CGFloat = 4

    var body: some View {
        ZStack {
            path.stroke(SetupSceneView.ink, style: StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round))
            path.stroke(SetupSceneView.ink.opacity(0.35),
                        style: StrokeStyle(lineWidth: width * 0.6 * scale, lineCap: .round, lineJoin: .round))
                .offset(x: 1.8 * scale, y: 1.4 * scale)
        }
    }
}

// A child seen from the side, facing right, drawn as a soft pencil outline; it either reaches forward to the iPad or rests with fists by its tummy.
private struct SketchChild: View {
    enum Pose { case reaching, resting }

    let pose: Pose
    let height: CGFloat

    var body: some View {
        let h = height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * h, y: y * h) }
        let skin = SetupSceneView.paper
        let ink = SetupSceneView.ink

        let torso = Path { path in
            path.move(to: p(0.25, 0.22))
            path.addQuadCurve(to: p(0.17, 0.33), control: p(0.17, 0.24))
            path.addQuadCurve(to: p(0.18, 0.6), control: p(0.15, 0.48))
            path.addQuadCurve(to: p(0.2, 0.98), control: p(0.22, 0.8))
            path.addLine(to: p(0.25, 0.98))
            path.addQuadCurve(to: p(0.29, 0.66), control: p(0.26, 0.78))
            path.addQuadCurve(to: p(0.34, 0.98), control: p(0.32, 0.8))
            path.addLine(to: p(0.39, 0.98))
            path.addQuadCurve(to: p(0.38, 0.58), control: p(0.4, 0.75))
            path.addQuadCurve(to: p(0.36, 0.28), control: p(0.42, 0.4))
            path.addQuadCurve(to: p(0.3, 0.22), control: p(0.35, 0.23))
            path.closeSubpath()
        }
        let head = Path(ellipseIn: CGRect(x: 0.15 * h, y: 0.0, width: 0.25 * h, height: 0.25 * h))
        let farArm = arm(pose == .reaching ? [p(0.27, 0.3), p(0.43, 0.37), p(0.6, 0.3)]
                                           : [p(0.26, 0.31), p(0.27, 0.46), p(0.36, 0.5)])
        let nearArm = arm(pose == .reaching ? [p(0.31, 0.32), p(0.45, 0.47), p(0.63, 0.46)]
                                            : [p(0.31, 0.32), p(0.3, 0.5), p(0.4, 0.55)])
        let hands = pose == .reaching ? [p(0.6, 0.3), p(0.63, 0.46)] : [p(0.36, 0.5), p(0.4, 0.55)]

        return ZStack(alignment: .topLeading) {
            Ellipse()
                .fill(ink.opacity(0.12))
                .frame(width: 0.34 * h, height: 0.04 * h)
                .position(p(0.3, 0.99))
            tube(farArm, width: 0.07 * h, skin: skin.opacity(0.95), ink: ink)
            torso.fill(skin)
            Pencil(path: torso, scale: h / 640)
            tube(nearArm, width: 0.075 * h, skin: skin, ink: ink)
            ForEach(0..<2, id: \.self) { i in
                Circle()
                    .fill(skin)
                    .overlay(Circle().stroke(ink, lineWidth: 3.5 * h / 640))
                    .frame(width: 0.075 * h, height: 0.075 * h)
                    .position(hands[i])
            }
            head.fill(skin)
            Pencil(path: head, scale: h / 640)
            face(h: h, ink: ink)
        }
        .frame(width: 0.7 * h, height: h, alignment: .topLeading)
        .offset(x: 0.05 * h)
    }

    private func arm(_ points: [CGPoint]) -> Path {
        Path { path in
            path.move(to: points[0])
            path.addQuadCurve(to: points[2], control: points[1])
        }
    }

    // An outlined arm: a thick pencil line with a skin-coloured line inside it.
    private func tube(_ path: Path, width: CGFloat, skin: Color, ink: Color) -> some View {
        ZStack {
            path.stroke(ink, style: StrokeStyle(lineWidth: width + 7 * height / 640, lineCap: .round))
            path.stroke(skin, style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
    }

    private func face(h: CGFloat, ink: Color) -> some View {
        let smile = Path { path in
            path.move(to: CGPoint(x: 0.3 * h, y: 0.165 * h))
            path.addQuadCurve(to: CGPoint(x: 0.37 * h, y: 0.15 * h), control: CGPoint(x: 0.34 * h, y: 0.2 * h))
        }
        return ZStack(alignment: .topLeading) {
            Capsule().fill(ink).frame(width: 0.016 * h, height: 0.04 * h).position(x: 0.31 * h, y: 0.1 * h)
            Capsule().fill(ink).frame(width: 0.016 * h, height: 0.04 * h).position(x: 0.365 * h, y: 0.095 * h)
            smile.stroke(ink, style: StrokeStyle(lineWidth: 3.5 * h / 640, lineCap: .round))
        }
    }
}

#Preview(traits: .landscapeLeft) {
    GeometryReader { proxy in
        SetupSceneView(size: proxy.size, scale: proxy.size.width / 1561, finish: {})
    }
    .ignoresSafeArea()
}
