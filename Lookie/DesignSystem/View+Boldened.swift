//
//  View+Boldened.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 10/11/26.
//

import SwiftUI

extension View {
    func boldened(_ color: Color, by amount: CGFloat) -> some View {
        shadow(color: color, radius: 0, x: amount, y: 0)
            .shadow(color: color, radius: 0, x: 0, y: amount)
    }
}
