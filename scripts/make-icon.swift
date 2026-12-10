// Regenerates Resources/AppIcon.icns: `swift scripts/make-icon.swift` (needs iconutil, ships with macOS).
import AppKit

func png(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px) / 1024
    // macOS icon grid: 824pt rounded square centered in 1024.
    let tile = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let bg = NSBezierPath(roundedRect: tile, xRadius: 185 * s, yRadius: 185 * s)
    NSGradient(starting: NSColor(srgbRed: 0x15 / 255, green: 0x47 / 255, blue: 0x34 / 255, alpha: 1),
               ending: NSColor(srgbRed: 0x1f / 255, green: 0x72 / 255, blue: 0x52 / 255, alpha: 1))!.draw(in: bg, angle: -60)
    // Mouse: white outline body, button split line, wheel.
    let body = NSBezierPath(roundedRect: NSRect(x: 372 * s, y: 270 * s, width: 280 * s, height: 484 * s),
                            xRadius: 140 * s, yRadius: 140 * s)
    body.lineWidth = 32 * s
    NSColor.white.setStroke()
    body.stroke()
    let split = NSBezierPath()
    split.move(to: NSPoint(x: 372 * s, y: 560 * s))
    split.line(to: NSPoint(x: 652 * s, y: 560 * s))
    split.lineWidth = 24 * s
    split.stroke()
    NSColor.white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 492 * s, y: 590 * s, width: 40 * s, height: 100 * s),
                 xRadius: 20 * s, yRadius: 20 * s).fill()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let set = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: set)
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try png(base).write(to: set.appendingPathComponent("icon_\(base)x\(base).png"))
    try png(base * 2).write(to: set.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", set.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try p.run()
p.waitUntilExit()
exit(p.terminationStatus)
