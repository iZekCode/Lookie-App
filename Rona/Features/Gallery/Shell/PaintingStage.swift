//
//  PaintingStage.swift
//  Rona
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import Observation
import UIKit

// Drives the one-painting page: loads the picture from the iPad and removes it only after the child says yes.
@Observable
final class PaintingStage {
    private(set) var page: PaintingPage
    private(set) var image: UIImage?

    @ObservationIgnored private let repository: any GalleryRepository
    @ObservationIgnored private let thumbnails: GalleryThumbnails

    init(id: Painting.ID, repository: any GalleryRepository) {
        page = PaintingPage(id: id)
        self.repository = repository
        thumbnails = GalleryThumbnails(repository: repository)
    }

    func load() async {
        image = await thumbnails.image(for: page.id, maxPixels: GalleryThumbnails.fullPixels)
        page.pictureLoaded(found: image != nil)
    }

    func askToRemove() { page.askToRemove() }

    func keep() { page.keep() }

    // Marks the painting deleted; true when it worked and the page should leave.
    func confirmRemoval() async -> Bool {
        guard let id = page.confirmRemoval() else { return false }
        do {
            try await repository.delete(id: id)
            thumbnails.forget(id)
            return page.removalFinished(succeeded: true)
        } catch {
            return page.removalFinished(succeeded: false)
        }
    }
}
