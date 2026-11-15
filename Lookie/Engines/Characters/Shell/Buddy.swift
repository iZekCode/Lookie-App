//
//  Buddy.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SceneKit
import simd

// The character that follows one hand and paints with it; rubbing it over a sleeping character turns it into that one.
final class Buddy {
    let slot: Int
    private(set) var critter: Critter
    private(set) var mode: BuddyMode = .idle
    private(set) var tool: PaintTool
    var rubbingTool: PaintTool?
    var rubAmount: Float = 0

    init(slot: Int, tool: PaintTool, start: SIMD3<Float>) {
        self.slot = slot
        self.tool = tool
        critter = tool.critterKind.make(color: tool.color, at: start)
    }

    func setMode(_ newMode: BuddyMode) {
        mode = newMode
    }

    var toolPosition: SIMD3<Float> { critter.position.value }

    var toolSpeed: Float { critter.speed }

    var color: SIMD3<Float> { tool.color }
    var colorIndex: Int { tool.colorIndex }

    // Turns into another character right where it is, and gives back the old one so the page can remove it.
    func equip(_ newTool: PaintTool) -> Critter? {
        guard newTool != tool else { return nil }
        tool = newTool
        let old = critter
        critter = newTool.critterKind.make(color: newTool.color, at: old.position.value)
        critter.react(.surprised, for: 0.6)
        return old
    }
}
