//
//  AccountError.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 14/11/26.
//

import Foundation

// Why an account step did not happen, in words a page can show.
nonisolated enum AccountError: Error, Equatable, Sendable {
    case consentRequired
    case backupNotFinished
}
