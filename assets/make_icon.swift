// Icône de mSCREENS : carré d'appli plat (sans effet ni contour), un écran large et un écran en portrait.
// Usage : swift assets/make_icon.swift <sortie-1024.png>
import AppKit

let size = 1024
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                              hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255, blue: CGFloat(hex & 0xff) / 255, alpha: 1)
}
func fill(_ rect: NSRect, _ radius: CGFloat, _ hex: UInt32) {
    color(hex).setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

fill(NSRect(x: 100, y: 100, width: 824, height: 824), 186, 0x26231e)
// Écran large (orange) et son pied.
fill(NSRect(x: 190, y: 392, width: 440, height: 270), 34, 0xf08a52)
fill(NSRect(x: 380, y: 332, width: 60, height: 60), 4, 0xf4f1ec)
fill(NSRect(x: 300, y: 306, width: 220, height: 38), 19, 0xf4f1ec)
// Écran en portrait (bleu).
fill(NSRect(x: 664, y: 306, width: 170, height: 418), 34, 0x7db0d1)

NSGraphicsContext.restoreGraphicsState()
try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
