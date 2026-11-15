//
//  ReportScale.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

private struct ReportScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

// How much bigger or smaller the screen is than the 1561 point wide Figma page; every size on the report is multiplied by it.
extension EnvironmentValues {
    var reportScale: CGFloat {
        get { self[ReportScaleKey.self] }
        set { self[ReportScaleKey.self] = newValue }
    }
}
