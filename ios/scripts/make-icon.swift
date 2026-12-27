// Draws the app icon, the stackpose mark from the site's favicon (site/assets/favicon.svg in the stackpose repo):
// `swift scripts/make-icon.swift icon.png` in ios/. The App Store refuses an icon with an alpha channel, so take it out
// before copying it to App/Assets.xcassets/AppIcon.appiconset/AppIcon.png:
// `sips -s format jpeg -s formatOptions 100 icon.png --out icon.jpg && sips -s format png icon.jpg --out AppIcon.png`.
import AppKit

let size = 1024.0
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
let context = NSGraphicsContext.current!.cgContext

// Edge to edge: iOS rounds the corners itself.
context.setFillColor(NSColor(red: 0x1b / 255, green: 0x1b / 255, blue: 0x1d / 255, alpha: 1).cgColor)
context.fill(CGRect(x: 0, y: 0, width: size, height: size))

// The mark is 234 by 203 in the favicon's units, drawn here at 60% of the icon's width and centred.
let scale = size * 0.6 / 234
let origin = CGPoint(x: (size - 234 * scale) / 2, y: (size - 203 * scale) / 2)
let white = NSColor.white.cgColor
let signal = NSColor(red: 0x29 / 255, green: 0x79 / 255, blue: 0xff / 255, alpha: 1).cgColor
let bars: [(x: Double, y: Double, width: Double, height: Double, color: CGColor)] = [
    (0, 0, 234, 56, white),
    (0, 81, 153, 41, white),
    (171, 81, 63, 41, signal),
    (0, 148, 234, 55, white),
]
for bar in bars {
    // The SVG counts y down from the top; Core Graphics counts it up from the bottom.
    let rect = CGRect(x: origin.x + bar.x * scale, y: size - origin.y - (bar.y + bar.height) * scale, width: bar.width * scale, height: bar.height * scale)
    context.setFillColor(bar.color)
    context.addPath(CGPath(roundedRect: rect, cornerWidth: 9 * scale, cornerHeight: 9 * scale, transform: nil))
    context.fillPath()
}

NSGraphicsContext.current = nil
try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
