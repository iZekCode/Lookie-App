//
//  RoomClock.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation
import Observation

// Which time of day the 3D rooms show, shared by the home room and the gallery: the real clock, unless the debug menu on Home forces morning, day, sunset or night.
@MainActor
@Observable
final class RoomClock {
    var forced: TimeOfDay?

    var time: TimeOfDay { forced ?? TimeOfDay(date: .now) }
}
