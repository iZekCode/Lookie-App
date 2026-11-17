//
//  View+PointerInput.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import SwiftUI

extension View {
    // Lets fingers or the Pencil paint on this view, two at once; put it only over the canvas, never over buttons.
    func pointerInput(_ input: PointerInput) -> some View {
        overlay { PointerTouchView(input: input) }
    }
}
