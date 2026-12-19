//
//  CanvasDraftShelf.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 18/12/26.
//

import Observation

// The one unfinished painting on this iPad: knows whether there is one, and saves, opens or throws it away.
@MainActor
@Observable
final class CanvasDraftShelf {
    private(set) var hasDraft = false

    @ObservationIgnored private let files: CanvasDraftFiles
    @ObservationIgnored private var lastTicket = 0
    @ObservationIgnored private var lastDiscard = 0

    init(files: CanvasDraftFiles = CanvasDraftFiles()) {
        self.files = files
    }

    func load() async {
        let found = await files.check()
        if lastTicket == 0 { hasDraft = found }
    }

    // A number for a save or a delete; take it at the moment it is asked for, so they count in that order.
    func takeTicket() -> Int {
        lastTicket += 1
        return lastTicket
    }

    @discardableResult
    func save(_ draft: CanvasDraft, paint: PaintCopy?, ticket: Int) async -> Bool {
        let saved = await files.save(draft, paint: paint, ticket: ticket)
        if saved, ticket > lastDiscard { hasDraft = true }
        return saved
    }

    func open() async -> OpenedCanvasDraft? {
        let opened = await files.open()
        if opened == nil { hasDraft = false }
        return opened
    }

    // The painting is gone for the app at once; the returned task ends when its files are gone too.
    @discardableResult
    func discard() -> Task<Void, Never> {
        let ticket = takeTicket()
        lastDiscard = ticket
        hasDraft = false
        return Task { [files] in await files.remove(ticket: ticket) }
    }
}
