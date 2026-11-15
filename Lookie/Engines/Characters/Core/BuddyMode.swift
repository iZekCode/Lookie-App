//
//  BuddyMode.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

// What a hand's buddy does for the hand's shape: nothing, move around, or paint.
nonisolated enum BuddyMode: Equatable, Sendable {
    case idle, roam, paint

    static func mode(for pose: HandPose?) -> BuddyMode {
        guard let pose else { return .idle }
        switch pose {
        case .open: return .roam
        case .fist: return .paint
        }
    }
}
