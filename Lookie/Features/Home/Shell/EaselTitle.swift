//
//  EaselTitle.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 15/11/26.
//

import UIKit

// Paints the app name in the empty top half of the easel drawing, in the same hand-written font and colours as the title on the buttons.
enum EaselTitle {
    // Returns a copy of the drawing with the title centred in its top half (the bottom half is left as it is).
    static func drawing(_ picture: UIImage, title: String) -> UIImage {
        _ = Theme.signFont(size: 1)
        let size = picture.size
        let area = CGRect(x: 0, y: 0, width: size.width, height: (size.height * picture.scale / 2).rounded(.down) / picture.scale)
        let letters = coloredTitle(title, in: area.size, scale: picture.scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = picture.scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            picture.draw(at: .zero)
            letters?.draw(in: area)
        }
    }

    // The title in a gradient from orange through pink to blue, on a clear background: the gradient is drawn first, then only the letters are kept.
    private static func coloredTitle(_ title: String, in size: CGSize, scale: CGFloat) -> UIImage? {
        func font(_ points: CGFloat) -> UIFont { UIFont(name: "Schoolbell-Regular", size: points) ?? .systemFont(ofSize: points, weight: .heavy) }
        let probe = (title as NSString).size(withAttributes: [.font: font(100)])
        guard probe.width > 0 else { return nil }
        let chosen = font(min(100 * size.width * 0.62 / probe.width, size.height * 0.6))
        let attributes: [NSAttributedString.Key: Any] = [.font: chosen, .foregroundColor: UIColor.black]
        let text = (title as NSString).size(withAttributes: attributes)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        let letters = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            (title as NSString).draw(at: CGPoint(x: (size.width - text.width) / 2, y: (size.height - text.height) / 2), withAttributes: attributes)
        }
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let cg = context.cgContext
            let colors = [UIColor(red: 1, green: 0.45, blue: 0.3, alpha: 1).cgColor,
                          UIColor(red: 0.95, green: 0.35, blue: 0.65, alpha: 1).cgColor,
                          UIColor(red: 0.4, green: 0.55, blue: 1, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.5, 1]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: 0), options: [])
            }
            letters.draw(in: CGRect(origin: .zero, size: size), blendMode: .destinationIn, alpha: 1)
        }
    }
}
