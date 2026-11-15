//
//  GalleryStage.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation

// Drives the gallery pages: loads the paintings from the iPad, and removes one only after the child says yes.
@Observable
final class GalleryStage {
    private(set) var paintings: [Painting] = []
    private(set) var isLoaded = false
    private(set) var removal = RemovalAsk()

    @ObservationIgnored private let repository: any GalleryRepository
    @ObservationIgnored let thumbnails: GalleryThumbnails

    init(repository: any GalleryRepository) {
        self.repository = repository
        thumbnails = GalleryThumbnails(repository: repository)
    }

    var tiles: [GalleryTile] { paintings.map(GalleryTile.init) }

    var days: [GalleryDay] { GalleryDay.group(paintings) }

    // The painting the question is about, for showing its picture in the question.
    var asked: Painting? { removal.pending.flatMap { id in paintings.first { $0.id == id } } }

    func load() async {
        paintings = GalleryOrder.shown((try? await repository.paintings()) ?? [])
        isLoaded = true
    }

    func ask(about id: Painting.ID) { removal.ask(about: id) }

    func cancelRemoval() { removal.cancel() }

    // Hides the painting at once, then marks it deleted; if that fails the list is read again.
    func confirmRemoval() async {
        guard let id = removal.confirm() else { return }
        paintings = GalleryOrder.removing(id, from: paintings)
        thumbnails.forget(id)
        do {
            try await repository.delete(id: id)
        } catch {
            await load()
        }
    }
}
