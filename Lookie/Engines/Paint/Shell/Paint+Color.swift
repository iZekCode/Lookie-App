//
//  Paint+Color.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 07/11/26.
//

import UIKit

// Turns a paint colour into the colour type UIKit uses.
extension Paint {
    static func platform(_ c: SIMD3<Float>, alpha: CGFloat = 1) -> UIColor {
        UIColor(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: alpha)
    }
}
