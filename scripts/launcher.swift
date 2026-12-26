import CoreGraphics
import Foundation
import ImageIO

// iOS requires a square, opaque icon. Keep the original Android artwork
// proportional and composite its transparent border onto the launcher white.
let input = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2])
guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
      let logo = CGImageSourceCreateImageAtIndex(source, 0, nil),
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8,
                              bytesPerRow: 4096, space: space,
                              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
    fatalError("Cannot decode launcher image")
}
let edge: CGFloat = 1024
context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
context.fill(CGRect(x: 0, y: 0, width: edge, height: edge))
let scale = edge / CGFloat(max(logo.width, logo.height))
let w = CGFloat(logo.width) * scale
let h = CGFloat(logo.height) * scale
context.interpolationQuality = .high
context.draw(logo, in: CGRect(x: (edge - w) / 2, y: (edge - h) / 2, width: w, height: h))
guard let icon = context.makeImage(),
      let destination = CGImageDestinationCreateWithURL(output as CFURL, "public.png" as CFString, 1, nil) else {
    fatalError("Cannot create icon")
}
CGImageDestinationAddImage(destination, icon, nil)
guard CGImageDestinationFinalize(destination) else { fatalError("Cannot write icon") }
