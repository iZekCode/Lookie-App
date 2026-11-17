//
//  Sfx.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// Every sound effect the app can ask for; the notes on each case say what the event numbers mean.
nonisolated enum Sfx: UInt8, Sendable, CaseIterable {
    case blip      // a character lays a bead of paint (a = height 0…1, b = pan)
    case pop       // something pops (b = pan)
    case fanfare   // a creature is born
    case swap      // tried to save an empty canvas (b = pan)
    case fizzle    // transform with nothing to inflate
    case gurgle    // a character rubbing in a paint pot (a = progress 0…1, b = pan)
    case pick      // a character soaks up a new color (a = color index, b = pan)
    case honk      // clown horn: "ha-HONK"
    case critter   // a brush animal's little chat (a = animal 0…3, b = pan, c = 1 happy twinkle mid-stroke, 2 goodbye as the brush lifts); the hello and the pulled "wiii" are recorded clips, see CritterClip
    case spurt     // paint squirts out of the brush as a stroke starts (a = speed 0…1, b = pan)
    case flow      // a soft stream of paint while the brush moves, played every ~0.1 s (a = speed 0…1, b = pan)
    case drop      // a small bubble or drip of paint (a = pitch 0…1, b = pan, c = 1 for the drop as the brush lifts, 2 for the big bloop when a hold starts)
    case gluk      // a round "gluk" of ink while the brush is held (a = how long it was held 0…1, b = pan, c = 0…1 picks the pitch)
    case inkFlow   // ink or water running out of a held brush, played every ~0.1 s (a = how long it was held 0…1, b = pan)
    case stretch   // one long "wiii" while the painting is pulled, sent every frame (a = how far it is pulled 0…1, or below 0 to end it, b = pan, c = pull speed 0…1, negative while it eases back)
    case squish    // a soft rubbery press as a fist grabs the painting or a hand brushes it (a = strength 0…1, b = pan)
    case snap      // the painting let go: a "boi-oing" that springs home (a = how far it was pulled 0…1, b = pan)
}
