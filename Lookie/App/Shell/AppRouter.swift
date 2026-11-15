//
//  AppRouter.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 04/11/26.
//

import Observation
import SwiftUI

// Knows which page is on screen, and whether the profile sheet is open over it; changing the route shows a different page.
@Observable
final class AppRouter {
    private(set) var route: Route
    var showsProfile = false

    init(route: Route = .home) {
        self.route = route
    }

    func go(_ next: Route) {
        withAnimation(.easeInOut(duration: 0.35)) { route = next }
    }

    func home() { go(.home) }

    func openProfile() { showsProfile = true }
}
