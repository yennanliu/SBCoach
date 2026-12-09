// Draws the 1024×1024 app icon: an S-turn carved across an orange-to-sunset gradient.
// Usage: swift scripts/make-icon.swift App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import AppKit

let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext
let s = CGFloat(size)

// Background gradient.
let colors = [CGColor(red: 1.0, green: 0.62, blue: 0.20, alpha: 1), CGColor(red: 0.93, green: 0.30, blue: 0.20, alpha: 1)]
let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])

// The S-turn track.
let path = CGMutablePath()
path.move(to: CGPoint(x: s * 0.50, y: s * 0.90))
path.addCurve(to: CGPoint(x: s * 0.50, y: s * 0.50), control1: CGPoint(x: s * 0.10, y: s * 0.80), control2: CGPoint(x: s * 0.10, y: s * 0.55))
path.addCurve(to: CGPoint(x: s * 0.50, y: s * 0.10), control1: CGPoint(x: s * 0.90, y: s * 0.45), control2: CGPoint(x: s * 0.90, y: s * 0.20))
ctx.setLineCap(.round)
ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.35))
ctx.setLineWidth(s * 0.11)
ctx.addPath(path)
ctx.strokePath()
ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
ctx.setLineWidth(s * 0.045)
ctx.addPath(path)
ctx.strokePath()

// The board, tilted on its edge at the end of the turn.
ctx.translateBy(x: s * 0.5, y: s * 0.12)
ctx.rotate(by: -0.35)
ctx.setFillColor(CGColor(red: 0.12, green: 0.14, blue: 0.22, alpha: 1))
ctx.addPath(CGPath(roundedRect: CGRect(x: -s * 0.17, y: -s * 0.035, width: s * 0.34, height: s * 0.07),
                   cornerWidth: s * 0.035, cornerHeight: s * 0.035, transform: nil))
ctx.fillPath()

NSGraphicsContext.current = nil
let out = URL(fileURLWithPath: CommandLine.arguments[1])
// App Store Connect rejects an app icon with an alpha channel (ITMS-90717): flatten it onto an opaque bitmap.
let opaque = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                       space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
opaque.draw(rep.cgImage!, in: CGRect(x: 0, y: 0, width: s, height: s))
try! NSBitmapImageRep(cgImage: opaque.makeImage()!).representation(using: .png, properties: [:])!.write(to: out)
print("wrote \(out.path)")
