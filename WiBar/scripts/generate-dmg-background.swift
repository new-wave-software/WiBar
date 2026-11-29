#!/usr/bin/env swift
// Generates the DMG window background (1x + 2x) used by scripts/make-dmg.sh.
// Run from the repo root:  swift scripts/generate-dmg-background.swift <out-dir>
//
// Palette matches scripts/generate-appicon.swift.

import AppKit

let bgTop = NSColor(srgbRed: 0.180, green: 0.192, blue: 0.220, alpha: 1)      // #2E3138
let bgBottom = NSColor(srgbRed: 0.090, green: 0.098, blue: 0.114, alpha: 1)   // #17191D

// Window content size in points; must match WINDOW_W/WINDOW_H in make-dmg.sh.
let W: CGFloat = 620, H: CGFloat = 400

func drawBackground() {
    let full = NSRect(x: 0, y: 0, width: W, height: H)
    NSGradient(starting: bgTop, ending: bgBottom)!.draw(in: full, angle: -90)

    // Title.
    var titleFont = NSFont.systemFont(ofSize: 30, weight: .bold)
    if let rounded = titleFont.fontDescriptor.withDesign(.rounded),
       let f = NSFont(descriptor: rounded, size: titleFont.pointSize) { titleFont = f }
    let title = NSAttributedString(string: "WiBar", attributes: [
        .font: titleFont,
        .foregroundColor: NSColor.white.withAlphaComponent(0.95),
    ])
    let tb = title.boundingRect(with: full.size, options: [.usesLineFragmentOrigin])
    title.draw(at: NSPoint(x: full.midX - tb.width / 2, y: H - 76))

    let sub = NSAttributedString(string: "Drag WiBar into your Applications folder", attributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium),
        .foregroundColor: NSColor.white.withAlphaComponent(0.55),
    ])
    let sb = sub.boundingRect(with: full.size, options: [.usesLineFragmentOrigin])
    sub.draw(at: NSPoint(x: full.midX - sb.width / 2, y: H - 100))

    // Arrow between the two icon slots (icons sit at y = 200 from the top,
    // i.e. y = 200 in flipped Finder coords; centers land at x = 160 and 460).
    let y: CGFloat = H - 200
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 268, y: y))
    arrow.line(to: NSPoint(x: 344, y: y))
    arrow.lineWidth = 3
    arrow.lineCapStyle = .round
    NSColor.white.withAlphaComponent(0.35).setStroke()
    arrow.stroke()

    let head = NSBezierPath()
    head.move(to: NSPoint(x: 352, y: y))
    head.line(to: NSPoint(x: 336, y: y + 9))
    head.line(to: NSPoint(x: 336, y: y - 9))
    head.close()
    NSColor.white.withAlphaComponent(0.35).setFill()
    head.fill()

    // Light pills behind the Finder item names. Finder draws those names black
    // in Light mode and the DMG cannot change that, so give them a light plate.
    // Names sit just under the 128 pt icons, centered ~282 pt from the top.
    let labelY = H - 282
    NSColor.white.withAlphaComponent(0.85).setFill()
    for x: CGFloat in [160, 460] {
        let pill = NSRect(x: x - 60, y: labelY - 11, width: 120, height: 22)
        NSBezierPath(roundedRect: pill, xRadius: 11, yRadius: 11).fill()
    }
}

func render(scale: CGFloat, to url: URL) {
    let px = NSSize(width: W * scale, height: H * scale)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                               pixelsWide: Int(px.width), pixelsHigh: Int(px.height),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: W, height: H)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    drawBackground()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: url)
}

let outDir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
render(scale: 1, to: outDir.appendingPathComponent("background.png"))
render(scale: 2, to: outDir.appendingPathComponent("background@2x.png"))
print("wrote background.png / background@2x.png to \(outDir.path)")
