//
//  HandCursor.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Where a camera hand is: an open hand or a fist in a soft bubble.
struct HandCursor: View {
    let fist: Bool

    var body: some View {
        Text(fist ? "✊" : "🖐️")
            .font(.system(size: 28))
            .frame(width: 56, height: 56)
            .background((fist ? Color.pink : Color.blue).opacity(0.75).gradient, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
            .scaleEffect(fist ? 0.85 : 1)
            .animation(.spring(duration: 0.2), value: fist)
    }
}

#Preview {
    HStack { HandCursor(fist: false); HandCursor(fist: true) }.padding()
}
