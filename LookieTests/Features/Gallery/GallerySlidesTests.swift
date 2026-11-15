//
//  GallerySlidesTests.swift
//  LookieTests
//
//  Created by Filbert Naldo Wijaya on 09/11/26.
//

import Testing
@testable import Lookie

struct GallerySlidesTests {
    @Test func anEmptyGalleryStillHasOneSlide() {
        let slides = GallerySlides(paintingCount: 0)
        #expect(slides.slideCount == 1)
        #expect(slides.paintings(on: 0).isEmpty)
    }

    @Test func theFirstSlideHoldsFourAndLaterSlidesHoldFive() {
        #expect(GallerySlides(paintingCount: 4).slideCount == 1)
        #expect(GallerySlides(paintingCount: 5).slideCount == 2)
        #expect(GallerySlides(paintingCount: 9).slideCount == 2)
        #expect(GallerySlides(paintingCount: 10).slideCount == 3)
        #expect(GallerySlides(paintingCount: 14).slideCount == 3)
        #expect(GallerySlides(paintingCount: 15).slideCount == 4)
    }

    @Test func everyPaintingHangsOnExactlyOneSlide() {
        for count in 0...40 {
            let slides = GallerySlides(paintingCount: count)
            let hung = (0..<slides.slideCount).flatMap { Array(slides.paintings(on: $0)) }
            #expect(hung == Array(0..<count), "\(count)")
        }
    }

    @Test func aSlideNeverHoldsMoreThanItsSpots() {
        let slides = GallerySlides(paintingCount: 33)
        for slide in 0..<slides.slideCount {
            let spots = slide == 0 ? GalleryRoomLayout.firstAnchors : GalleryRoomLayout.laterAnchors
            #expect(slides.paintings(on: slide).count <= spots.count)
        }
    }

    @Test func aPaintingIsFoundOnTheSlideThatHoldsIt() {
        let slides = GallerySlides(paintingCount: 22)
        for slide in 0..<slides.slideCount {
            for index in slides.paintings(on: slide) {
                #expect(slides.slide(containing: index) == slide, "\(index)")
            }
        }
    }

    @Test func aPlaceOutsideTheRowLandsOnTheNearestSlide() {
        let slides = GallerySlides(paintingCount: 7)
        #expect(slides.slide(containing: -3) == 0)
        #expect(slides.slide(containing: 99) == 1)
    }

    @Test func slidesOutsideTheGalleryAreEmpty() {
        let slides = GallerySlides(paintingCount: 6)
        #expect(slides.paintings(on: 5).isEmpty)
        #expect(slides.paintings(on: -1).isEmpty)
    }

    @Test func steppingStopsAtBothEnds() {
        let slides = GallerySlides(paintingCount: 12)
        #expect(slides.stepped(from: 0, by: -1) == 0)
        #expect(slides.stepped(from: 0, by: 1) == 1)
        #expect(slides.stepped(from: 2, by: 1) == 2)
        #expect(slides.stepped(from: 1, by: -1) == 0)
    }
}
