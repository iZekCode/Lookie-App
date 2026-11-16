//
//  WallStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 16/11/26.
//

import Foundation
import Observation
import UIKit

// Drives the shared gallery room as the wall of one page: hangs its frames, scrolls them with a finger, and tells the page where each frame is on the screen so words and buttons can sit on it.
@MainActor
@Observable
final class WallStage {
    let room: GalleryRoom
    private(set) var frames: [WallFrame] = []
    private(set) var offset: Float = 0
    private(set) var popupFrame: WallFrame?

    private var scroll = WallScroll(limit: 0)
    private var viewSize = CGSize(width: 1600, height: 1000)
    private var popupDepth: Float = GalleryRoomLayout.cameraDistance
    private var lastTick: Date?

    init(room: GalleryRoom) {
        self.room = room
    }

    private var aspect: Float { Float(viewSize.width / max(viewSize.height, 1)) }

    private var wallDepth: Float { GalleryRoomLayout.cameraDistance - GalleryRoomLayout.frameDepth }

    // How tall the wall looks on the screen at the frames' distance, in metres.
    var visibleHeight: Float {
        2 * wallDepth * Float(tan(GalleryRoomLayout.horizontalFOV * .pi / 360)) / aspect
    }

    private var metresPerPoint: Float { visibleHeight / Float(max(viewSize.height, 1)) }

    var needsTick: Bool { scroll.isMoving }

    // How high above the floor the camera looks, in metres; a frame at this height is in the middle of the screen.
    var eyeHeight: Float { GalleryRoomLayout.cameraHeight(aspect: aspect) }

    func setViewSize(_ size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        viewSize = size
        room.layout(aspect: aspect)
    }

    // Hangs these frames and starts at the top; `scrollLimit` is how many metres the wall may move up.
    func show(_ frames: [WallFrame], scrollLimit: Float = 0) {
        self.frames = frames
        scroll = WallScroll(limit: scrollLimit)
        apply()
        room.showWall(frames)
    }

    // A finger moved this many points up the screen.
    func dragged(by points: CGFloat) {
        scroll.drag(by: Float(points) * metresPerPoint)
        apply()
    }

    // The finger left the glass while moving this many points a second up the screen.
    func released(velocity: CGFloat) {
        scroll.release(velocity: Float(velocity) * metresPerPoint)
        lastTick = nil
    }

    // Called every screen frame while the wall is still moving.
    func tick(_ date: Date) {
        defer { lastTick = date }
        guard let lastTick else { return }
        scroll.step(by: Float(date.timeIntervalSince(lastTick)))
        apply()
    }

    private func apply() {
        offset = scroll.offset
        room.moveWall(y: offset)
    }

    func setPaper(id: String, image: UIImage?) {
        room.setPaper(id: id, image: image)
    }

    // MARK: Where things are

    // The frame's box on the screen in view UV (0 to 1, y down).
    func rect(of id: String) -> CGRect {
        guard let frame = frames.first(where: { $0.id == id }) else { return .zero }
        return GalleryRoomLayout.screenRect(center: [frame.center.x, frame.center.y + offset], size: frame.size, cameraX: 0, aspect: aspect)
    }

    // The box of a frame's paper on the screen, inside its wooden edge, in view UV.
    func paperRect(of id: String) -> CGRect {
        guard let frame = frames.first(where: { $0.id == id }) else { return .zero }
        let paper = room.paperSize(of: id)
        return GalleryRoomLayout.screenRect(center: [frame.center.x, frame.center.y + offset], size: paper, cameraX: 0, aspect: aspect)
    }

    // Where a wall point (metres, as in `WallFrame.center`) is on the screen now; for words that scroll with the wall.
    func point(x: Float, y: Float) -> CGPoint {
        let rect = GalleryRoomLayout.screenRect(center: [x, y + offset], size: .zero, cameraX: 0, aspect: aspect)
        return CGPoint(x: rect.midX, y: rect.midY)
    }

    var popupRect: CGRect {
        guard let popupFrame else { return .zero }
        return GalleryRoomLayout.screenRect(center: popupFrame.center, size: popupFrame.size, cameraX: 0, aspect: aspect, depth: popupDepth)
    }

    // The frame under a point in view UV; the popup first, then the last hung frame.
    func id(at point: CGPoint) -> String? {
        if let popupFrame, popupRect.contains(point) { return popupFrame.id }
        return frames.last { rect(of: $0.id).contains(point) }?.id
    }

    // MARK: Popup

    func showPopup(_ frame: WallFrame?, depth: Float = 3) {
        popupFrame = frame
        popupDepth = depth
        room.showPopup(frame, depth: depth)
    }

    func setPopupPaper(_ image: UIImage?) {
        room.setPopupPaper(image)
    }

    func dim(_ opacity: CGFloat?) {
        if let opacity { room.addDim(opacity: opacity) } else { room.removeDim() }
    }
}
