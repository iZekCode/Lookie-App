//
//  LaunchLoader.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import Foundation

// The heavy things (like the 3D rooms) that load while the black screen shows at launch; add each new one with `add`.
@MainActor
final class LaunchLoader {
    private var jobs: [Task<Void, Never>] = []

    func add(_ work: @escaping @MainActor () async -> Void) {
        jobs.append(Task { await work() })
    }

    // Returns when everything added so far has loaded.
    func finished() async {
        for job in jobs { await job.value }
    }
}
