//
//  View+PointerInput.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import SwiftUI

extension View {
    func pointerInput(_ input: PointerInput) -> some View {
        overlay { PointerTouchView(input: input) }
    }
}
