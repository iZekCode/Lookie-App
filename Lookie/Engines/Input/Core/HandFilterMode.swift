//
//  HandFilterMode.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 20/11/26.
//

// How the app tells the child's hands apart from the hands of people behind; `original` is how it worked before (any two hands, the first body), and a grown-up can switch on the calibration page to compare.
nonisolated enum HandFilterMode: String, CaseIterable, Sendable {
    case original
    case bodyLock
    case personMask

    var title: String {
        switch self {
        case .original: return "Original"
        case .bodyLock: return "Body lock"
        case .personMask: return "Person mask"
        }
    }

    var maximumHandCount: Int { self == .original ? 2 : 4 }
}
