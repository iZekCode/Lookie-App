//
//  TemplateMakerPrompt.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 13/11/26.
//

// PROTOTYPE (branch prototype/custom-template-lab): not production code yet.

import Foundation

// PROTOTYPE: the words sent to the model. A photo is first described in words, then drawn from that description; a chat idea is drawn straight away.
nonisolated enum TemplateMakerPrompt {
    // Step 1 for a photo: a short structured description, no drawing yet.
    static let describeRules = """
    You look at a photo a child took and describe its main subject so that someone who cannot see the photo \
    can draw it as a simple outline for young children. Describe only the one main subject; ignore the background, \
    colours, light, shadows and texture.

    Reply in exactly this format, in English, short phrases only:
    Subject: what it is, in 1 to 4 words (for example "sitting cat", "toy car")
    Title: short Indonesian name, 1 to 3 words
    View: front, side (facing left or right), top, or three-quarter
    Silhouette: the overall outer shape as simple geometric pieces (circle, oval, rectangle, triangle), \
    with their sizes compared to each other and how they join
    Parts: the 1 to 4 biggest inner or attached parts, each with where it sits (top, left, centre...) and its rough size
    Face: which face features show (eyes, nose, mouth) and where; or "none"
    """

    // The drawing rules, shared by a chat idea and a photo description.
    static let drawRules = """
    You make a tracing template for young children (3 to 7 years old). \
    They paint it on an easel by moving a fist and arm in the air, so lines must be big, smooth and few.

    Reply with JSON only: {"title": string, "paths": [string], "eyes": [[x, y]]}
    - title: short Indonesian name for the subject, 1 to 3 words (for example "Kucing", "Rumah Pohon").
    - Canvas is 1600 wide and 1000 tall, y points down. Centre the drawing; keep it inside x 400 to 1200 and y 120 to 880.
    - paths: 2 to 10 strokes. Each stroke is one continuous line drawn without lifting the hand, written as SVG path data \
    with absolute commands only (M, L, C, Z) and numbers separated by spaces, e.g. "M 700 300 L 760 280 C 800 270 840 280 870 310".
    - Outline the recognisable silhouette first, then add 1 to 4 big inner lines (wings, ears, a window). \
    No shading, hatching, text, background, ground line or tiny details. No stroke shorter than 150 units.
    - eyes: 0 to 2 dots for a face, as [x, y]. Do not draw eyes as circles inside paths.
    - The input is either a short idea from a child, or a description of a photo in the format \
    Subject / Title / View / Silhouette / Parts / Face. For a description, use its Title, follow the Silhouette pieces, \
    their sizes and how they join, add the Parts where it says, and put eyes only if Face lists eyes.
    """

    static func describeRequest(hint: String?) -> String {
        "Describe the main subject of this photo." + (hint.map { " Hint from the child: \($0)." } ?? "")
    }

    static func drawRequest(idea: String) -> String { "Idea: \(idea)" }

    static func drawRequest(description: String) -> String { "Description:\n\(description)" }
}
