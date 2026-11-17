//
//  HandCursor.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 08/11/26.
//

import SwiftUI

// Where a camera hand is: a drawn open hand or fist. The open picture is a right hand (thumb to the left) and the fist picture is a left hand (thumb to the right), so each is mirrored for the other side.
struct HandCursor: View {
    let fist: Bool
    var slot = 1

    var body: some View {
        Image(decorative: fist ? "handFist" : "handOpen")
            .resizable()
            .scaledToFit()
            .frame(width: 84, height: 84)
            .scaleEffect(x: (fist ? slot == 1 : slot == 0) ? -1 : 1, y: 1)
            .shadow(color: .black.opacity(0.25), radius: 5, y: 3)
            .scaleEffect(fist ? 0.9 : 1)
            .animation(.spring(duration: 0.2), value: fist)
    }
}

#Preview {
    HStack { HandCursor(fist: false, slot: 0); HandCursor(fist: false); HandCursor(fist: true, slot: 0); HandCursor(fist: true) }
        .padding()
        .background(.gray)
}
