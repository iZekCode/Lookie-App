//
//  StrokeRecording.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Foundation

// Everything painted in one sitting, in order, so it can be laid down again; a very long sitting is thinned.
nonisolated struct StrokeRecording: Equatable, Sendable {
    static let formatVersion = 1
    static let maxEvents = 24_000

    private(set) var events: [RecordedEvent]

    init(events: [RecordedEvent] = []) {
        self.events = events
    }

    var isEmpty: Bool { events.isEmpty }

    var timeline: ReplayTimeline { ReplayTimeline(eventTimes: events.map(\.t)) }

    // A recording needs at least two moments in time to be worth watching.
    var canReplay: Bool { timeline.duration > 0 }

    // Adds an event; once the count passes twice the limit it is thinned down to the limit.
    mutating func append(_ event: RecordedEvent) {
        events.append(event)
        if events.count > 2 * Self.maxEvents {
            self = thinned(toAtMost: Self.maxEvents)
        }
    }
}
