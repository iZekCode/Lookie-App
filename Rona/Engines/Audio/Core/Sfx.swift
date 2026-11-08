//
//  Sfx.swift
//  Rona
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
    case splash    // a palm slaps the wet painting (a = strength 0…1, b = pan)
    case sproing   // a fist catches the paint like a rubber band (b = pan)
    case wobble    // the paint lets go and jiggles home like jelly (b = pan)
    case whistleUp // slide whistle swoops up (two fists pull apart)
    case whistleDown // slide whistle swoops down (two fists let go)
    case quack     // a rubber duck (b = pan)
    case splat     // a hard slap of wet paint (a = strength 0…1, b = pan)
    case honk      // clown horn: "ha-HONK"
    case bonk      // a wooden cartoon "bonk" (b = pan)
    case chicken   // a rubber chicken squawk (b = pan)
    case slurp     // a wet smear (a = speed 0…1, b = pan)
    case poof      // a soft spore puff (b = pan)
    case ooze      // a gloopy rising bubble while a brush is held still (a = hold 0…1, b = pan)
    case note      // a timelapse note (a = place on the pentatonic scale 0…1, b = pan, c = timbre 0 to 3)
    case pour      // thick paint pouring out of a held brush: a wet rush with bubbles (a = hold 0…1, b = pan)
}
